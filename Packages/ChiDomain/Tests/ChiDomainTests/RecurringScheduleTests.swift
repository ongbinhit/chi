import ChiDomain
import Foundation
import Testing

struct RecurringScheduleTests {
    private func next(_ moment: Date, _ frequency: Frequency, anchor: Int) -> Date {
        RecurringSchedule.next(after: moment, frequency: frequency, anchorDay: anchor)
    }

    private func item(start: Date, next: Date, frequency: Frequency = .monthly, active: Bool = true) -> RecurringItem {
        RecurringItem(title: "Tiền nhà", amount: Money(5_500_000), categoryID: UUID(), frequency: frequency, startDate: start, nextDueDate: next, isActive: active)
    }

    @Test("T-DOM-REC-01 mốc 31: 31/1 → 28/2 → 31/3")
    func endOfMonth() {
        let february = next(date(2027, 1, 31), .monthly, anchor: 31)
        #expect(february == date(2027, 2, 28))
        #expect(next(february, .monthly, anchor: 31) == date(2027, 3, 31))
    }

    @Test("T-DOM-REC-02 mốc 29 vào năm nhuận")
    func leapYear() {
        #expect(next(date(2028, 1, 29), .monthly, anchor: 29) == date(2028, 2, 29))
    }

    @Test("T-DOM-REC-03 hằng tuần cộng 7 ngày; hằng năm từ 29/2 sang năm không nhuận là 28/2")
    func weeklyAndYearly() {
        #expect(next(date(2026, 11, 28), .weekly, anchor: 28) == date(2026, 12, 5))
        #expect(next(date(2028, 2, 29), .yearly, anchor: 29) == date(2029, 2, 28))
        #expect(next(date(2029, 2, 28), .yearly, anchor: 29) == date(2030, 2, 28))
        #expect(next(date(2031, 2, 28), .yearly, anchor: 29) == date(2032, 2, 29))
    }

    @Test("T-DOM-REC-04 đến hạn hôm nay")
    func dueToday() {
        let due = RecurringSchedule.due(item(start: date(2026, 10, 28), next: date(2026, 11, 28)), now: testNow)
        #expect(due.dates == [date(2026, 11, 28)])
        #expect(due.nextDueDate == date(2026, 12, 28))
    }

    @Test("T-DOM-REC-05 bỏ lỡ 20 kỳ thì sinh 12, nhảy qua hôm nay")
    func catchUp() {
        let start = date(2026, 7, 11)
        let due = RecurringSchedule.due(item(start: start, next: start, frequency: .weekly), now: testNow)
        #expect(due.dates.count == 12)
        #expect(due.dates.first == start)
        #expect(due.nextDueDate > testNow)
        #expect(due.nextDueDate == date(2026, 12, 5))
    }

    @Test("T-DOM-REC-06 khoản đang tắt không sinh gì")
    func inactive() {
        let paused = item(start: date(2026, 1, 1), next: date(2026, 11, 1), active: false)
        let due = RecurringSchedule.due(paused, now: testNow)
        #expect(due.dates.isEmpty && due.nextDueDate == date(2026, 11, 1))
    }

    @Test("Chưa đến hạn thì không sinh")
    func notYet() {
        let due = RecurringSchedule.due(item(start: date(2026, 12, 5), next: date(2026, 12, 5)), now: testNow)
        #expect(due.dates.isEmpty && due.nextDueDate == date(2026, 12, 5))
    }
}
