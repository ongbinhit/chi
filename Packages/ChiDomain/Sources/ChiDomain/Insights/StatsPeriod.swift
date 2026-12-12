import Foundation

/// A period shown on W08 and used for filters: a half-open interval [start, end) (BR-STAT-02).
public struct StatsPeriod: Hashable, Sendable {
    public enum Kind: String, CaseIterable, Sendable {
        case week
        case month
        case year
        case custom

        public var title: String {
            switch self {
            case .week: "Tuần"
            case .month: "Tháng"
            case .year: "Năm"
            case .custom: "Tùy chọn"
            }
        }
    }

    public let kind: Kind
    public let interval: DateInterval

    public init(kind: Kind, interval: DateInterval) {
        self.kind = kind
        self.interval = interval
    }

    /// The week, month or year containing `date`.
    public static func containing(_ date: Date, kind: Kind, calendar: Calendar = .chi) -> StatsPeriod {
        let component: Calendar.Component = switch kind {
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        case .custom: .day
        }
        let interval = calendar.dateInterval(of: component, for: date) ?? DateInterval(start: date, duration: 0)
        return StatsPeriod(kind: kind, interval: interval)
    }

    /// From the start of `from` to the end of `to`, both days included.
    public static func custom(from: Date, to: Date, calendar: Calendar = .chi) -> StatsPeriod {
        let start = calendar.startOfDay(for: min(from, to))
        let lastDay = calendar.startOfDay(for: max(from, to))
        let end = calendar.date(byAdding: .day, value: 1, to: lastDay) ?? lastDay
        return StatsPeriod(kind: .custom, interval: DateInterval(start: start, end: end))
    }

    /// The period `count` steps away: the previous month for -1. A custom period moves by its own length.
    public func shifted(by count: Int, calendar: Calendar = .chi) -> StatsPeriod {
        switch kind {
        case .week, .month, .year:
            let component: Calendar.Component = kind == .week ? .weekOfYear : (kind == .month ? .month : .year)
            let moved = calendar.date(byAdding: component, value: count, to: interval.start) ?? interval.start
            return .containing(moved, kind: kind, calendar: calendar)
        case .custom:
            let days = calendar.dateComponents([.day], from: interval.start, to: interval.end).day ?? 1
            let start = calendar.date(byAdding: .day, value: days * count, to: interval.start) ?? interval.start
            let end = calendar.date(byAdding: .day, value: days * count, to: interval.end) ?? interval.end
            return StatsPeriod(kind: .custom, interval: DateInterval(start: start, end: end))
        }
    }

    public func contains(_ date: Date) -> Bool {
        date >= interval.start && date < interval.end
    }

    /// BR-STAT-04: the previous period to compare against. While this period is still running, the previous one
    /// is cut to the same elapsed time: 1–27/11 against 1–27/10, never past the end of a shorter month.
    public func previousComparable(now: Date, calendar: Calendar = .chi) -> DateInterval {
        let previous = shifted(by: -1, calendar: calendar).interval
        guard contains(now) else { return previous }
        let elapsed = now.timeIntervalSince(interval.start)
        return DateInterval(start: previous.start, end: min(previous.start.addingTimeInterval(elapsed), previous.end))
    }

    /// `Tuần 24/11 – 30/11`, `Tháng 11, 2026`, `Năm 2026`, `01/11 – 15/11/2026`.
    public func title(calendar: Calendar = .chi) -> String {
        let lastDay = calendar.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
        switch kind {
        case .week:
            return "Tuần \(DisplayFormat.dayMonth(interval.start, calendar: calendar)) – \(DisplayFormat.dayMonth(lastDay, calendar: calendar))"
        case .month:
            let parts = calendar.dateComponents([.month, .year], from: interval.start)
            return "Tháng \(parts.month ?? 0), \(parts.year ?? 0)"
        case .year:
            return "Năm \(calendar.component(.year, from: interval.start))"
        case .custom:
            return "\(DisplayFormat.dayMonth(interval.start, calendar: calendar)) – \(DisplayFormat.date(lastDay, calendar: calendar))"
        }
    }
}
