import Foundation

/// One bar of the spending trend on W08 (BR-STAT-05).
public struct TrendBucket: Hashable, Sendable {
    /// Start of the day or month, or the period's start when it begins mid-month.
    public let start: Date
    public let total: Money

    public init(start: Date, total: Money) {
        self.start = start
        self.total = total
    }
}

/// Spending totals for W01, W08 and W08-01 (docs/sd/04-business-logic.md, 4.5; docs/pd/02-domain.md, 2.6).
/// Every function filters by the half-open interval itself, so callers may pass a wider set of transactions.
public enum Insights {
    /// BR-STAT-01.
    public static func total(_ items: [TransactionItem], in interval: DateInterval) -> Money {
        Money(items.reduce(0) { $0 + (interval.containsHalfOpen($1.occurredAt) ? $1.amount.dong : 0) })
    }

    /// BR-STAT-03: whole percent, rounded half away from zero. Nil when the previous period spent nothing ("—").
    public static func changePercent(current: Money, previous: Money) -> Int? {
        guard previous.dong != 0 else { return nil }
        let percent = Double(current.dong - previous.dong) / Double(previous.dong) * 100
        return Int(percent.rounded(.toNearestOrAwayFromZero))
    }

    /// BR-STAT-06, 07, 10: one row per top-level category that spent something, its subcategories rolled in and
    /// hidden categories included. Largest first, so the first row is the top category (BR-STAT-07).
    public static func topLevelTotals(_ items: [TransactionItem], categories: [CategoryItem], in interval: DateInterval) -> [CategoryTotal] {
        let byID = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let parents = Set(categories.compactMap(\.parentID))
        var sums: [UUID: (dong: Int64, count: Int)] = [:]
        for item in items where interval.containsHalfOpen(item.occurredAt) {
            guard let category = byID[item.categoryID] else { continue }
            let topID = category.parentID ?? category.id
            sums[topID, default: (0, 0)].dong += item.amount.dong
            sums[topID, default: (0, 0)].count += 1
        }
        let rows = sums.compactMap { id, sum -> CategoryTotal? in
            guard sum.dong > 0, let category = byID[id] else { return nil }
            return CategoryTotal(category: category, total: Money(sum.dong), count: sum.count, hasChildren: parents.contains(id))
        }
        return rows.sorted(by: largestFirst)
    }

    /// BR-STAT-09: each subcategory of `parentID` that spent something, plus "(chung)" for transactions filed
    /// directly under the parent when that is above zero. Largest first.
    public static func childTotals(_ items: [TransactionItem], parentID: UUID, categories: [CategoryItem], in interval: DateInterval) -> [CategoryTotal] {
        let byID = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard let parent = byID[parentID] else { return [] }
        var sums: [UUID: (dong: Int64, count: Int)] = [:]
        for item in items where interval.containsHalfOpen(item.occurredAt) {
            guard item.categoryID == parentID || byID[item.categoryID]?.parentID == parentID else { continue }
            sums[item.categoryID, default: (0, 0)].dong += item.amount.dong
            sums[item.categoryID, default: (0, 0)].count += 1
        }
        let rows = sums.compactMap { id, sum -> CategoryTotal? in
            guard sum.dong > 0 else { return nil }
            if id == parentID {
                return CategoryTotal(category: parent, total: Money(sum.dong), count: sum.count, isDirectParentRow: true)
            }
            return byID[id].map { CategoryTotal(category: $0, total: Money(sum.dong), count: sum.count) }
        }
        return rows.sorted(by: largestFirst)
    }

    /// BR-STAT-06: `37%`, `<1%` for a sliver, `0%` for nothing.
    public static func shareText(_ part: Money, of total: Money) -> String {
        guard part.dong > 0, total.dong > 0 else { return "0%" }
        let percent = Double(part.dong) / Double(total.dong) * 100
        if percent < 1 {
            return "<1%"
        }
        return "\(Int(percent.rounded(.toNearestOrAwayFromZero)))%"
    }

    /// BR-STAT-05: a bar per day for a week, a month or a custom range up to 31 days; a bar per month for a year or
    /// a longer range. Days or months without spending get a zero bar.
    public static func trend(_ items: [TransactionItem], period: StatsPeriod, calendar: Calendar = .chi) -> [TrendBucket] {
        let interval = period.interval
        let component = bucketComponent(for: period, calendar: calendar)
        var starts: [Date] = []
        var cursor = interval.start
        while cursor < interval.end {
            starts.append(cursor)
            guard let next = calendar.dateInterval(of: component, for: cursor)?.end, next > cursor else { break }
            cursor = next
        }
        var sums = [Int64](repeating: 0, count: starts.count)
        for item in items where interval.containsHalfOpen(item.occurredAt) {
            if let index = starts.lastIndex(where: { $0 <= item.occurredAt }) {
                sums[index] += item.amount.dong
            }
        }
        return zip(starts, sums).map { TrendBucket(start: $0, total: Money($1)) }
    }

    /// W01's trend line: the running total by day of month, from day 1 through the day containing `upTo`.
    public static func cumulativeByDay(_ items: [TransactionItem], month: DateInterval, upTo: Date, calendar: Calendar = .chi) -> [(day: Int, total: Money)] {
        let period = StatsPeriod(kind: .month, interval: month)
        let end = min(upTo, month.end)
        var running = Money.zero
        return trend(items, period: period, calendar: calendar).compactMap { bucket in
            guard bucket.start <= end, bucket.start < month.end else { return nil }
            running = running + bucket.total
            return (calendar.component(.day, from: bucket.start), running)
        }
    }

    private static func bucketComponent(for period: StatsPeriod, calendar: Calendar) -> Calendar.Component {
        switch period.kind {
        case .week, .month: return .day
        case .year: return .month
        case .custom:
            let days = calendar.dateComponents([.day], from: period.interval.start, to: period.interval.end).day ?? 0
            return days > 31 ? .month : .day
        }
    }

    private static func largestFirst(_ lhs: CategoryTotal, _ rhs: CategoryTotal) -> Bool {
        if lhs.total != rhs.total { return lhs.total > rhs.total }
        if lhs.isDirectParentRow != rhs.isDirectParentRow { return !lhs.isDirectParentRow }
        return lhs.category.sortOrder < rhs.category.sortOrder
    }
}

public extension DateInterval {
    /// [start, end): every period in chi. is half-open (BR-STAT-02).
    func containsHalfOpen(_ date: Date) -> Bool {
        date >= start && date < end
    }
}
