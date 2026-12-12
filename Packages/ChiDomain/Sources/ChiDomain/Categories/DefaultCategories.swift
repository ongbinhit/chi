import Foundation

/// One of the categories created at first launch (docs/sd/03-data.md, 3.5).
public struct DefaultCategory: Equatable, Sendable {
    public let key: String
    public let name: String
    public let iconKey: String
    public let colorKey: String
}

/// A step of BR-DM-14 that Data applies; all steps run in one write.
public enum RestoreStep: Equatable, Sendable {
    /// Still there (found by `defaultKey`): back to its name, icon and colour, top-level and shown. `keepName` when
    /// another top-level category already uses the default name.
    case reset(id: UUID, to: DefaultCategory, keepName: Bool, sortOrder: Int)
    /// Deleted, but a user category with the same name exists: give it the key and keep it as it is.
    case adopt(id: UUID, key: String, sortOrder: Int)
    /// Deleted: create it again.
    case create(DefaultCategory, sortOrder: Int)
    /// A category the person made: placed after the defaults, in its current order.
    case reorder(id: UUID, sortOrder: Int)
}

public enum DefaultCategories {
    /// SD 3.5. Colours take palette keys "1"… in turn (`CategoryPalette` in DesignSystem has 25).
    public static let all: [DefaultCategory] = [
        ("food", "Ăn uống", "fork.knife"),
        ("coffee", "Cà phê", "cup.and.saucer"),
        ("shopping", "Mua sắm", "bag"),
        ("transport", "Di chuyển", "car"),
        ("fuel", "Xăng xe", "fuelpump"),
        ("home", "Nhà cửa", "house"),
        ("utilities", "Điện nước", "bolt"),
        ("health", "Sức khỏe", "cross.case"),
        ("entertainment", "Giải trí", "gamecontroller"),
        ("education", "Giáo dục", "book"),
        ("family", "Gia đình", "figure.2.and.child.holdinghands"),
        ("travel", "Du lịch", "airplane"),
        ("subscriptions", "Dịch vụ định kỳ", "arrow.triangle.2.circlepath"),
        ("gifts", "Quà tặng", "gift"),
        ("other", "Khác", "ellipsis.circle")
    ].enumerated().map { index, entry in
        DefaultCategory(key: entry.0, name: entry.1, iconKey: entry.2, colorKey: String(index + 1))
    }

    /// The categories to create at first launch (SD 3.5), top-level in this order.
    public static func seed(now: Date) -> [CategoryItem] {
        all.enumerated().map { index, item in
            CategoryItem(name: item.name, iconKey: item.iconKey, colorKey: item.colorKey, sortOrder: index, defaultKey: item.key, createdAt: now)
        }
    }

    /// BR-DM-14 [Đề xuất]. Never deletes a category the person made and never touches transactions.
    public static func restorePlan(current: [CategoryItem]) -> [RestoreStep] {
        var steps: [RestoreStep] = []
        var claimed = Set<UUID>()
        for (index, item) in all.enumerated() {
            if let existing = current.first(where: { $0.defaultKey == item.key }) {
                let nameTaken = current.contains { $0.id != existing.id && $0.isTopLevel && CategoryRules.sameName($0.name, item.name) }
                steps.append(.reset(id: existing.id, to: item, keepName: nameTaken, sortOrder: index))
                claimed.insert(existing.id)
            } else if let twin = current.first(where: { $0.isTopLevel && $0.defaultKey == nil && !claimed.contains($0.id) && CategoryRules.sameName($0.name, item.name) }) {
                steps.append(.adopt(id: twin.id, key: item.key, sortOrder: index))
                claimed.insert(twin.id)
            } else {
                steps.append(.create(item, sortOrder: index))
            }
        }
        let others = current
            .filter { $0.isTopLevel && !claimed.contains($0.id) && $0.defaultKey == nil }
            .sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
        for (offset, category) in others.enumerated() {
            steps.append(.reorder(id: category.id, sortOrder: all.count + offset))
        }
        return steps
    }
}
