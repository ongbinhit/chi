import Foundation

/// Spending in one category over a period (BR-STAT-06, BR-STAT-09).
public struct CategoryTotal: Identifiable, Hashable, Sendable {
    public let category: CategoryItem
    public let total: Money
    public let count: Int
    /// A top-level category whose total includes subcategories, so W08 can open W08-01 for it.
    public let hasChildren: Bool
    /// W08-01's "{name} (chung)" row: transactions filed directly under the parent.
    public let isDirectParentRow: Bool

    public init(category: CategoryItem, total: Money, count: Int, hasChildren: Bool = false, isDirectParentRow: Bool = false) {
        self.category = category
        self.total = total
        self.count = count
        self.hasChildren = hasChildren
        self.isDirectParentRow = isDirectParentRow
    }

    public var id: String {
        category.id.uuidString + (isDirectParentRow ? "-direct" : "")
    }

    public var displayName: String {
        isDirectParentRow ? "\(category.name) (chung)" : category.name
    }
}
