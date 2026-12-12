import ChiDomain
import Foundation
import SwiftData

/// A new or edited category from W09-04.
public struct CategoryDraft: Sendable {
    /// Nil to create.
    public var id: UUID?
    public var name: String
    public var parentID: UUID?
    public var iconKey: String
    /// Nil when creating a subcategory: it takes the parent's colour (BR-DM-04 [Đề xuất]).
    public var colorKey: String?
    public var isFavorite: Bool

    public init(id: UUID? = nil, name: String, parentID: UUID? = nil, iconKey: String, colorKey: String?, isFavorite: Bool = false) {
        self.id = id
        self.name = name
        self.parentID = parentID
        self.iconKey = iconKey
        self.colorKey = colorKey
        self.isFavorite = isFavorite
    }
}

/// Categories and the BR-DM rules that change them (docs/pd/03-data.md, 3.6). Every write is one save.
@MainActor
public final class CategoryRepository {
    private let store: Store
    private let settings: SettingsStore

    init(store: Store, settings: SettingsStore) {
        self.store = store
        self.settings = settings
    }

    // MARK: Reading

    public func all() -> [CategoryItem] {
        store.all(CategoryRecord.self).map(\.item)
    }

    public func category(_ id: UUID?) -> CategoryItem? {
        guard let id else { return nil }
        return record(id)?.item
    }

    /// Siblings under `parentID` (top level for nil) in the order of `categorySortMode` (BR-DM-12).
    public func children(of parentID: UUID?, includeHidden: Bool) -> [CategoryItem] {
        let everything = all()
        let siblings = everything.filter { $0.parentID == parentID && (includeHidden || CategoryRules.isVisible($0, in: everything)) }
        return CategorySorter.sorted(siblings, mode: settings.categorySortMode, stats: stats(for: everything))
    }

    /// Every category in picker order: each top-level category followed by its subcategories (C01, W09-03).
    public func ordered(includeHidden: Bool) -> [CategoryItem] {
        let everything = all()
        let stats = stats(for: everything)
        let mode = settings.categorySortMode
        let shown = { (category: CategoryItem) in includeHidden || CategoryRules.isVisible(category, in: everything) }
        let top = CategorySorter.sorted(everything.filter { $0.isTopLevel && shown($0) }, mode: mode, stats: stats)
        return top.flatMap { parent in
            [parent] + CategorySorter.sorted(everything.filter { $0.parentID == parent.id && shown($0) }, mode: mode, stats: stats)
        }
    }

    public func hasChildren(_ id: UUID) -> Bool {
        store.fetch(FetchDescriptor<CategoryRecord>(predicate: #Predicate { $0.parentID == id })).isEmpty == false
    }

    /// What points at a category (BR-DM-07, 08).
    public func usage(_ id: UUID) -> CategoryUsage {
        let transactions = (try? store.context.fetchCount(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.categoryID == id }))) ?? 0
        let recurring = (try? store.context.fetchCount(FetchDescriptor<RecurringExpenseRecord>(predicate: #Predicate { $0.categoryID == id }))) ?? 0
        let payees = (try? store.context.fetchCount(FetchDescriptor<PayeeRecord>(predicate: #Predicate { $0.rememberCategory && $0.defaultCategoryID == id }))) ?? 0
        return CategoryUsage(transactions: transactions, recurring: recurring, rememberingPayees: payees)
    }

    /// C01's suggestion group when paying `payeeID` (BR-CAT-02, 03, BR-DM-11).
    public func suggestions(payeeID: UUID?) -> [CategoryItem] {
        var payee: PayeeItem?
        var lastCategoryID: UUID?
        if let payeeID {
            payee = store.fetch(FetchDescriptor<PayeeRecord>(predicate: #Predicate { $0.id == payeeID })).first?.item
            var latest = FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.payeeID == payeeID }, sortBy: TransactionRepository.newestFirst)
            latest.fetchLimit = 1
            lastCategoryID = store.fetch(latest).first?.categoryID
        }
        return CategorySuggester.suggestions(payee: payee, lastCategoryID: lastCategoryID, ordered: ordered(includeHidden: true))
    }

    // MARK: Writing

    /// BR-DM-01, 04, DI-06. Creating appends to the end of its group; moving to another parent appends there too.
    @discardableResult
    public func save(_ draft: CategoryDraft) throws(RepositoryError) -> CategoryItem {
        let everything = all()
        let name: String
        do {
            name = try CategoryRules.validatedName(draft.name, parentID: draft.parentID, excluding: draft.id, in: everything)
            try CategoryRules.validateParent(draft.parentID, for: draft.id, in: everything)
        } catch {
            throw .category(error)
        }
        let nextOrder = everything.filter { $0.parentID == draft.parentID && $0.id != draft.id }.count
        let parentColor = everything.first { $0.id == draft.parentID }?.colorKey

        return try store.write {
            if let id = draft.id {
                guard let record = record(id) else { throw RepositoryError.notFound }
                if record.parentID != draft.parentID {
                    record.parentID = draft.parentID
                    record.sortOrder = nextOrder
                }
                record.name = name
                record.iconKey = draft.iconKey
                if let color = draft.colorKey { record.colorKey = color }
                record.isFavorite = draft.isFavorite
                return record.item
            }
            let item = CategoryItem(name: name, parentID: draft.parentID, iconKey: draft.iconKey,
                                    colorKey: draft.colorKey ?? parentColor ?? "1", sortOrder: nextOrder,
                                    isFavorite: draft.isFavorite, createdAt: store.now())
            store.context.insert(CategoryRecord(item))
            return item
        }
    }

    /// BR-DM-05, DI-08. Only the flag of `id` changes; its subcategories hide through DI-09 when read.
    public func setHidden(_ id: UUID, _ hidden: Bool) throws(RepositoryError) {
        guard let record = record(id) else { throw .notFound }
        if hidden {
            do { try CategoryRules.validateHide(id, in: all()) } catch { throw .category(error) }
        }
        try store.write { record.isHidden = hidden }
    }

    /// BR-DM-11.
    public func setFavorite(_ id: UUID, _ favorite: Bool) throws(RepositoryError) {
        guard let record = record(id) else { throw .notFound }
        try store.write { record.isFavorite = favorite }
    }

    /// BR-DM-13: drag and drop within one parent, renumbering `sortOrder` 0…n−1. Only in manual sort mode.
    public func move(parentID: UUID?, from offsets: IndexSet, to destination: Int) throws(RepositoryError) {
        let current = store.all(CategoryRecord.self).filter { $0.parentID == parentID }.sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
        // Same result as SwiftUI's move(fromOffsets:toOffset:), which this package cannot import.
        let moving = offsets.compactMap { current.indices.contains($0) ? current[$0] : nil }
        var siblings = current.enumerated().filter { !offsets.contains($0.offset) }.map(\.element)
        let insertAt = min(max(destination - offsets.filter { $0 < destination }.count, 0), siblings.count)
        siblings.insert(contentsOf: moving, at: insertAt)
        try store.write {
            for (index, record) in siblings.enumerated() { record.sortOrder = index }
        }
    }

    /// BR-DM-07: only an unused category without subcategories.
    public func delete(_ id: UUID) throws(RepositoryError) {
        guard let record = record(id) else { throw .notFound }
        do {
            guard try CategoryRules.deleteDecision(id, usage: usage(id), in: all()) == .confirmDelete else { throw RepositoryError.category(.invalidTarget) }
        } catch let error as CategoryRuleError {
            throw .category(error)
        } catch {
            throw .category(.invalidTarget)
        }
        try store.write { store.context.delete(record) }
    }

    /// BR-DM-08, DI-03: move every transaction, recurring expense and remembering payee to `target`, then delete.
    public func delete(_ id: UUID, movingTo target: UUID) throws(RepositoryError) {
        let everything = all()
        guard let record = record(id) else { throw .notFound }
        guard !everything.contains(where: { $0.parentID == id }) else { throw .category(.hasChildren(record.name)) }
        guard CategoryRules.deleteTargets(for: id, in: everything).contains(where: { $0.id == target }) else { throw .category(.invalidTarget) }
        try store.write {
            reassign([id: target])
            store.context.delete(record)
        }
    }

    /// BR-DM-10. Returns how many transactions moved, for MSG-I07.
    @discardableResult
    public func merge(_ source: UUID, into target: UUID) throws(RepositoryError) -> Int {
        let everything = all()
        let plan: MergePlan
        do { plan = try CategoryRules.mergePlan(source: source, target: target, in: everything) } catch { throw .category(error) }
        let moved = plan.reassign.keys.reduce(0) { $0 + usage($1).transactions }
        return try store.write {
            reassign(plan.reassign)
            var order = everything.filter { $0.parentID == target }.count
            for id in plan.reparent {
                guard let child = record(id) else { continue }
                child.parentID = target
                child.sortOrder = order
                order += 1
            }
            for id in plan.delete {
                if let doomed = record(id) { store.context.delete(doomed) }
            }
            return moved
        }
    }

    /// BR-DM-14 [Đề xuất].
    public func restoreDefaults() throws(RepositoryError) {
        let steps = DefaultCategories.restorePlan(current: all())
        let now = store.now()
        try store.write {
            for step in steps {
                switch step {
                case let .reset(id, item, keepName, order):
                    guard let record = record(id) else { continue }
                    if !keepName { record.name = item.name }
                    record.iconKey = item.iconKey
                    record.colorKey = item.colorKey
                    record.parentID = nil
                    record.isHidden = false
                    record.sortOrder = order
                case let .adopt(id, key, order):
                    guard let record = record(id) else { continue }
                    record.defaultKey = key
                    record.sortOrder = order
                case let .create(item, order):
                    store.context.insert(CategoryRecord(CategoryItem(name: item.name, iconKey: item.iconKey, colorKey: item.colorKey,
                                                                     sortOrder: order, defaultKey: item.key, createdAt: now)))
                case let .reorder(id, order):
                    record(id)?.sortOrder = order
                }
            }
        }
    }

    // MARK: Helpers

    /// Moves transactions, recurring expenses and remembered categories, inside the caller's write.
    private func reassign(_ mapping: [UUID: UUID]) {
        for record in store.all(TransactionRecord.self) {
            if let target = mapping[record.categoryID] { record.categoryID = target }
        }
        for record in store.all(RecurringExpenseRecord.self) {
            if let target = mapping[record.categoryID] { record.categoryID = target }
        }
        for record in store.all(PayeeRecord.self) {
            if let id = record.defaultCategoryID, let target = mapping[id] { record.defaultCategoryID = target }
        }
    }

    private func stats(for categories: [CategoryItem]) -> [UUID: CategoryStats] {
        guard settings.categorySortMode == .frequency || settings.categorySortMode == .amount else { return [:] }
        let now = store.now()
        let since = Calendar.chi.date(byAdding: .day, value: -CategorySorter.usageWindowDays, to: now) ?? now
        let recent = store.fetch(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.occurredAt >= since })).map(\.item)
        return CategorySorter.stats(recent, categories: categories, now: now)
    }

    private func record(_ id: UUID) -> CategoryRecord? {
        store.fetch(FetchDescriptor<CategoryRecord>(predicate: #Predicate { $0.id == id })).first
    }
}
