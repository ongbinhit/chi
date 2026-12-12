import Foundation

/// Due dates of recurring expenses (docs/sd/04-business-logic.md, 4.7; docs/pd/02-domain.md, 2.9).
/// Dates are midnight in the given calendar.
public enum RecurringSchedule {
    /// BR-REC-03.
    public static let maxCatchUp = 12

    /// BR-REC-04: the next due date after `date`. Monthly and yearly use `anchorDay`, the day of month of the start
    /// date, falling back to the month's last day: anchor 31 gives 31/1, 28/2, 31/3.
    public static func next(after date: Date, frequency: Frequency, anchorDay: Int, calendar: Calendar = .chi) -> Date {
        let day = calendar.startOfDay(for: date)
        let step: DateComponents
        switch frequency {
        case .weekly:
            return calendar.date(byAdding: .day, value: 7, to: day) ?? day
        case .monthly:
            step = DateComponents(month: 1)
        case .yearly:
            step = DateComponents(year: 1)
        }
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: day)) ?? day
        guard let target = calendar.date(byAdding: step, to: monthStart),
              let days = calendar.range(of: .day, in: .month, for: target)?.count
        else { return day }
        var parts = calendar.dateComponents([.year, .month], from: target)
        parts.day = min(anchorDay, days)
        return calendar.date(from: parts) ?? target
    }

    /// BR-REC-01, 03: the due dates from `nextDueDate` through today, at most 12, and the next due date after them.
    /// When more than 12 were missed, the rest are skipped without creating them [Đề xuất].
    public static func due(_ item: RecurringItem, now: Date, calendar: Calendar = .chi) -> (dates: [Date], nextDueDate: Date) {
        guard item.isActive else { return ([], item.nextDueDate) }
        let today = calendar.startOfDay(for: now)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return ([], item.nextDueDate) }
        let anchorDay = calendar.component(.day, from: item.startDate)
        var dates: [Date] = []
        var cursor = calendar.startOfDay(for: item.nextDueDate)
        while cursor < tomorrow {
            if dates.count < maxCatchUp {
                dates.append(cursor)
            }
            cursor = next(after: cursor, frequency: item.frequency, anchorDay: anchorDay, calendar: calendar)
        }
        return (dates, cursor)
    }
}
