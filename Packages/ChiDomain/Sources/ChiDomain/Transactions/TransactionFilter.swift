import Foundation

/// What W06 shows: set on C02, or by W01, W08 and W08-01 when they open W06 (docs/pd/02-domain.md, 2.10).
public struct TransactionFilter: Hashable, Sendable {
    public enum Period: Hashable, Sendable {
        case thisWeek
        case thisMonth
        case lastMonth
        case thisYear
        case all
        /// A custom range from C02, or the period W08 was showing.
        case range(StatsPeriod)

        public static let presets: [Period] = [.thisWeek, .thisMonth, .lastMonth, .thisYear, .all]

        public func title(calendar: Calendar = .chi) -> String {
            switch self {
            case .thisWeek: "Tuần này"
            case .thisMonth: "Tháng này"
            case .lastMonth: "Tháng trước"
            case .thisYear: "Năm nay"
            case .all: "Tất cả"
            case let .range(period): period.title(calendar: calendar)
            }
        }

        /// Nil for all time.
        public func interval(now: Date, calendar: Calendar = .chi) -> DateInterval? {
            switch self {
            case .thisWeek: StatsPeriod.containing(now, kind: .week, calendar: calendar).interval
            case .thisMonth: StatsPeriod.containing(now, kind: .month, calendar: calendar).interval
            case .lastMonth: StatsPeriod.containing(now, kind: .month, calendar: calendar).shifted(by: -1, calendar: calendar).interval
            case .thisYear: StatsPeriod.containing(now, kind: .year, calendar: calendar).interval
            case .all: nil
            case let .range(period): period.interval
            }
        }
    }

    public var period: Period
    /// Empty means every category. A parent includes its subcategories (BR-TXN-08).
    public var categoryIDs: Set<UUID>
    /// From W08-01's "(chung)" row: only transactions filed directly under this parent.
    public var directCategoryID: UUID?

    public init(period: Period = .thisMonth, categoryIDs: Set<UUID> = [], directCategoryID: UUID? = nil) {
        self.period = period
        self.categoryIDs = categoryIDs
        self.directCategoryID = directCategoryID
    }

    public static let `default` = TransactionFilter()

    public var isDefault: Bool { self == .default }

    /// BR-TXN-08. `parentID` is the parent of the transaction's category, if it is a subcategory. Both the category
    /// set and the direct category must match when both are set.
    public func matchesCategory(_ categoryID: UUID, parentID: UUID?) -> Bool {
        if let directCategoryID, categoryID != directCategoryID {
            return false
        }
        guard !categoryIDs.isEmpty else { return true }
        return categoryIDs.contains(categoryID) || parentID.map(categoryIDs.contains) == true
    }
}

public enum TransactionOrder {
    /// BR-TXN-07: newest `occurredAt` first; ties by newest `createdAt`.
    public static func newestFirst(_ lhs: TransactionItem, _ rhs: TransactionItem) -> Bool {
        if lhs.occurredAt != rhs.occurredAt {
            return lhs.occurredAt > rhs.occurredAt
        }
        return lhs.createdAt > rhs.createdAt
    }
}
