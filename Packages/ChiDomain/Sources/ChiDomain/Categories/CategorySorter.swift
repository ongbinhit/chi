import Foundation

/// Spending in a category over the sort window, subcategories rolled into their parent.
public struct CategoryStats: Equatable, Sendable {
    public var count: Int
    public var amount: Money

    public init(count: Int = 0, amount: Money = .zero) {
        self.count = count
        self.amount = amount
    }
}

/// BR-DM-12: the order of categories on W09-03 and wherever C01 opens. Sorts one group of siblings at a time.
public enum CategorySorter {
    /// [Đề xuất: 90 ngày].
    public static let usageWindowDays = 90

    /// Ties fall back to the manual order, then to creation time.
    public static func sorted(_ siblings: [CategoryItem], mode: CategorySortMode, stats: [UUID: CategoryStats]) -> [CategoryItem] {
        let manual: (CategoryItem, CategoryItem) -> Bool = { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
        switch mode {
        case .manual:
            return siblings.sorted(by: manual)
        case .name:
            let locale = Locale(identifier: "vi_VN")
            return siblings.sorted { lhs, rhs in
                let order = lhs.name.compare(rhs.name, options: .caseInsensitive, range: nil, locale: locale)
                return order == .orderedSame ? manual(lhs, rhs) : order == .orderedAscending
            }
        case .frequency:
            return siblings.sorted { lhs, rhs in
                let (a, b) = (stats[lhs.id]?.count ?? 0, stats[rhs.id]?.count ?? 0)
                return a == b ? manual(lhs, rhs) : a > b
            }
        case .amount:
            return siblings.sorted { lhs, rhs in
                let (a, b) = (stats[lhs.id]?.amount ?? .zero, stats[rhs.id]?.amount ?? .zero)
                return a == b ? manual(lhs, rhs) : a > b
            }
        }
    }

    /// Count and amount per category over the last 90 days up to `now`; a parent also counts its subcategories.
    public static func stats(_ items: [TransactionItem], categories: [CategoryItem], now: Date, calendar: Calendar = .chi) -> [UUID: CategoryStats] {
        guard let since = calendar.date(byAdding: .day, value: -usageWindowDays, to: now) else { return [:] }
        let parentOf = Dictionary(categories.compactMap { category in category.parentID.map { (category.id, $0) } }, uniquingKeysWith: { first, _ in first })
        var stats: [UUID: CategoryStats] = [:]
        for item in items where item.occurredAt >= since && item.occurredAt <= now {
            for id in [item.categoryID, parentOf[item.categoryID]].compactMap({ $0 }) {
                stats[id, default: CategoryStats()].count += 1
                stats[id, default: CategoryStats()].amount = stats[id, default: CategoryStats()].amount + item.amount
            }
        }
        return stats
    }
}
