import Foundation

/// A category change the rules refuse (docs/pd/02-domain.md, 2.8).
public enum CategoryRuleError: Error, Equatable, Sendable {
    /// BR-DM-01. The save button is disabled, so no message.
    case emptyName
    /// BR-DM-01. The field stops at 30 characters, so no message.
    case nameTooLong
    /// BR-DM-01 → MSG-E11.
    case duplicateName(String)
    /// DI-06. The editor never offers such a parent, so no message.
    case tooDeep
    /// DI-08 → MSG-E16.
    case lastVisible
    /// DI-07, BR-DM-09 → MSG-E17.
    case hasChildren(String)
    /// BR-DM-08, 10: a target the picker never offers.
    case invalidTarget
}

/// What points at a category, deciding how it can be deleted (BR-DM-07, 08).
public struct CategoryUsage: Equatable, Sendable {
    public var transactions: Int
    public var recurring: Int
    public var rememberingPayees: Int

    public init(transactions: Int = 0, recurring: Int = 0, rememberingPayees: Int = 0) {
        self.transactions = transactions
        self.recurring = recurring
        self.rememberingPayees = rememberingPayees
    }

    public var isEmpty: Bool { transactions + recurring + rememberingPayees == 0 }
}

public enum DeleteDecision: Equatable, Sendable {
    /// BR-DM-07: confirm with MSG-C03, then delete.
    case confirmDelete
    /// BR-DM-08: open W09-12 to move everything to another category, or hide instead.
    case chooseTargetOrHide
}

/// BR-DM-10 worked out ahead, so Data can apply it in one write.
public struct MergePlan: Equatable, Sendable {
    /// Every category whose transactions, recurring expenses and remembering payees move, to where they move.
    public var reassign: [UUID: UUID]
    /// The source's subcategories that become subcategories of the target.
    public var reparent: [UUID]
    /// Deleted after moving: the source and any subcategory merged into a same-named one of the target.
    public var delete: [UUID]
}

/// Category rules BR-DM and constraints DI-06..09 (docs/sd/04-business-logic.md, 4.9; docs/sd/03-data.md, 3.7).
public enum CategoryRules {
    public static let maxNameLength = 30
    private static let vietnamese = Locale(identifier: "vi_VN")

    /// BR-DM-01: the trimmed name, 1–30 characters, not used by a sibling (ignoring case). `id` is the category being
    /// edited, so it does not clash with itself.
    public static func validatedName(_ name: String, parentID: UUID?, excluding id: UUID?, in all: [CategoryItem]) throws(CategoryRuleError) -> String {
        let trimmed = name.trimmed
        guard !trimmed.isEmpty else { throw .emptyName }
        guard trimmed.count <= maxNameLength else { throw .nameTooLong }
        let clash = all.contains { $0.id != id && $0.parentID == parentID && sameName($0.name, trimmed) }
        guard !clash else { throw .duplicateName(trimmed) }
        return trimmed
    }

    /// DI-06: a parent must be a top-level category other than itself, and a category with subcategories cannot
    /// have a parent.
    public static func validateParent(_ parentID: UUID?, for id: UUID?, in all: [CategoryItem]) throws(CategoryRuleError) {
        guard let parentID else { return }
        guard parentID != id, let parent = all.first(where: { $0.id == parentID }), parent.isTopLevel else { throw .tooDeep }
        if let id, all.contains(where: { $0.parentID == id }) { throw .tooDeep }
    }

    /// DI-09: shown only when neither it nor its parent is hidden.
    public static func isVisible(_ category: CategoryItem, in all: [CategoryItem]) -> Bool {
        guard !category.isHidden else { return false }
        guard let parentID = category.parentID else { return true }
        return all.first { $0.id == parentID }.map { !$0.isHidden } ?? true
    }

    /// DI-08: hiding `id` (and so its subcategories) must leave at least one category visible.
    public static func validateHide(_ id: UUID, in all: [CategoryItem]) throws(CategoryRuleError) {
        let after = all.map { category in
            var copy = category
            if copy.id == id { copy.isHidden = true }
            return copy
        }
        guard after.contains(where: { isVisible($0, in: after) }) else { throw .lastVisible }
    }

    /// BR-DM-07..09.
    public static func deleteDecision(_ id: UUID, usage: CategoryUsage, in all: [CategoryItem]) throws(CategoryRuleError) -> DeleteDecision {
        guard let category = all.first(where: { $0.id == id }) else { throw .invalidTarget }
        guard !all.contains(where: { $0.parentID == id }) else { throw .hasChildren(category.name) }
        return usage.isEmpty ? .confirmDelete : .chooseTargetOrHide
    }

    /// BR-DM-08: visible categories other than `id` and its subcategories, in picker order.
    public static func deleteTargets(for id: UUID, in all: [CategoryItem]) -> [CategoryItem] {
        hierarchical(all).filter { $0.id != id && $0.parentID != id && isVisible($0, in: all) }
    }

    /// BR-DM-10: visible categories other than the source and its subcategories; top-level only when the source
    /// has subcategories, since those move under the target.
    public static func mergeTargets(for sourceID: UUID, in all: [CategoryItem]) -> [CategoryItem] {
        let sourceHasChildren = all.contains { $0.parentID == sourceID }
        return deleteTargets(for: sourceID, in: all).filter { !sourceHasChildren || $0.isTopLevel }
    }

    /// BR-DM-10. A subcategory of the source with the same name as one of the target's merges into it
    /// ([Đề xuất]); the rest move under the target.
    public static func mergePlan(source: UUID, target: UUID, in all: [CategoryItem]) throws(CategoryRuleError) -> MergePlan {
        guard source != target,
              all.contains(where: { $0.id == source }),
              let targetCategory = all.first(where: { $0.id == target }),
              targetCategory.parentID != source
        else { throw .invalidTarget }

        let sourceChildren = all.filter { $0.parentID == source }.sorted { $0.sortOrder < $1.sortOrder }
        guard sourceChildren.isEmpty || targetCategory.isTopLevel else { throw .invalidTarget }

        let targetChildren = all.filter { $0.parentID == target }
        var plan = MergePlan(reassign: [source: target], reparent: [], delete: [])
        for child in sourceChildren {
            if let twin = targetChildren.first(where: { sameName($0.name, child.name) }) {
                plan.reassign[child.id] = twin.id
                plan.delete.append(child.id)
            } else {
                plan.reparent.append(child.id)
            }
        }
        plan.delete.append(source)
        return plan
    }

    /// Top-level categories by `sortOrder`, each followed by its subcategories by `sortOrder`.
    public static func hierarchical(_ all: [CategoryItem]) -> [CategoryItem] {
        let byOrder: (CategoryItem, CategoryItem) -> Bool = { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
        return all.filter(\.isTopLevel).sorted(by: byOrder).flatMap { parent in
            [parent] + all.filter { $0.parentID == parent.id }.sorted(by: byOrder)
        }
    }

    static func sameName(_ lhs: String, _ rhs: String) -> Bool {
        lhs.trimmed.compare(rhs.trimmed, options: .caseInsensitive, range: nil, locale: vietnamese) == .orderedSame
    }
}
