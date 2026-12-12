import Foundation

/// What the app hands the home screen widget: spending per day and per top-level category over the last 400 days,
/// nothing else — no payees, account numbers, notes or transfer content. The widget works out this week, month or year
/// from it, so it stays right as days pass without the app being opened.
public struct SpendingSnapshot: Codable, Equatable, Sendable {
    /// The App Group both the app and the widget extension belong to.
    public static let appGroupID = "group.download.homelabx.chi"
    public static let fileName = "spending-snapshot.json"
    /// Enough for "this year" plus a month either side.
    public static let historyDays = 400

    /// In the App Group container, where the app writes it and the widget reads it. Nil without the App Group
    /// entitlement.
    public static var fileURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?.appending(path: fileName)
    }

    public struct Category: Codable, Equatable, Sendable {
        public let id: UUID
        public let name: String
        public let iconKey: String
        public let colorKey: String
        public let sortOrder: Int
    }

    public struct Spending: Codable, Equatable, Sendable {
        public let categoryID: UUID
        public let amount: Money

        public init(categoryID: UUID, amount: Money) {
            self.categoryID = categoryID
            self.amount = amount
        }
    }

    public struct Day: Codable, Equatable, Sendable {
        /// Midnight in Asia/Ho_Chi_Minh.
        public let start: Date
        /// One entry per top-level category with spending that day, in category order.
        public let spending: [Spending]
    }

    public var generatedAt: Date
    public var categories: [Category]
    public var days: [Day]

    public init(generatedAt: Date, categories: [Category], days: [Day]) {
        self.generatedAt = generatedAt
        self.categories = categories
        self.days = days
    }

    /// Subcategories roll into their parent (BR-STAT-06); hidden categories still count (BR-STAT-10).
    public static func make(_ items: [TransactionItem], categories: [CategoryItem], now: Date, calendar: Calendar = .chi) -> SpendingSnapshot {
        let byID = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let since = calendar.date(byAdding: .day, value: -historyDays, to: calendar.startOfDay(for: now)) ?? now
        var sums: [Date: [UUID: Int64]] = [:]
        for item in items where item.occurredAt >= since && item.occurredAt <= now {
            guard let category = byID[item.categoryID] else { continue }
            sums[calendar.startOfDay(for: item.occurredAt), default: [:]][category.parentID ?? category.id, default: 0] += item.amount.dong
        }
        let topLevel = categories.filter(\.isTopLevel).sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
        let order = Dictionary(topLevel.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        let used = Set(sums.values.flatMap(\.keys))
        let days = sums.keys.sorted().map { start in
            Day(start: start, spending: (sums[start] ?? [:])
                .filter { $0.value > 0 }
                .sorted { (order[$0.key] ?? .max) < (order[$1.key] ?? .max) }
                .map { Spending(categoryID: $0.key, amount: Money($0.value)) })
        }
        return SpendingSnapshot(
            generatedAt: now,
            categories: topLevel.filter { used.contains($0.id) }.map {
                Category(id: $0.id, name: $0.name, iconKey: $0.iconKey, colorKey: $0.colorKey, sortOrder: $0.sortOrder)
            },
            days: days
        )
    }

    /// The figures one widget shows for the week, month or year containing `now`.
    public func summary(_ kind: StatsPeriod.Kind, now: Date, calendar: Calendar = .chi) -> SpendingSummary {
        let period = StatsPeriod.containing(now, kind: kind, calendar: calendar)
        let items = days.flatMap { day in
            day.spending.map { TransactionItem(amount: $0.amount, occurredAt: day.start, source: .manual, categoryID: $0.categoryID) }
        }
        let buckets = Insights.trend(items, period: period, calendar: calendar)
        let total = Insights.total(items, in: period.interval)
        let elapsed = max(1, buckets.filter { $0.start <= now }.count)
        let named = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var perCategory: [UUID: Int64] = [:]
        for item in items where period.contains(item.occurredAt) {
            perCategory[item.categoryID, default: 0] += item.amount.dong
        }
        let shares = perCategory.compactMap { id, dong -> SpendingSummary.Share? in
            guard dong > 0, total.dong > 0, let category = named[id] else { return nil }
            return SpendingSummary.Share(name: category.name, iconKey: category.iconKey, colorKey: category.colorKey,
                                         share: Double(dong) / Double(total.dong), sortOrder: category.sortOrder)
        }
        .sorted { $0.share == $1.share ? $0.sortOrder < $1.sortOrder : $0.share > $1.share }
        return SpendingSummary(period: period, total: total, buckets: buckets, average: Money(total.dong / Int64(elapsed)), shares: shares)
    }
}

public struct SpendingSummary: Equatable, Sendable {
    public struct Share: Equatable, Sendable {
        public let name: String
        public let iconKey: String
        public let colorKey: String
        /// 0…1 of the period's total.
        public let share: Double
        let sortOrder: Int
    }

    public let period: StatsPeriod
    public let total: Money
    /// A bar per day (week, month) or per month (year), BR-STAT-05.
    public let buckets: [TrendBucket]
    /// Per elapsed bar, like Dime's dashed average line.
    public let average: Money
    /// Largest first.
    public let shares: [Share]
}
