import ChiDomain
import Testing

struct BudgetStatusTests {
    let budget = Money(1_000_000)

    @Test("T-DOM-BUD-01 mức cảnh báo theo mốc 80% và 100%")
    func levels() {
        #expect(BudgetStatus(budget: budget, spent: Money(799_999)).level == .normal)
        #expect(BudgetStatus(budget: budget, spent: Money(800_000)).level == .warning)
        #expect(BudgetStatus(budget: budget, spent: Money(1_000_000)).level == .exceeded)
        #expect(BudgetStatus(budget: budget, spent: Money(799_999)).percent == 79)
    }

    @Test("T-DOM-BUD-02..04 mốc bị vượt qua bởi một lần ghi")
    func crossing() {
        #expect(BudgetStatus.crossed(before: Money(700_000), after: Money(850_000), budget: budget) == .eightyPercent)
        #expect(BudgetStatus.crossed(before: Money(700_000), after: Money(1_200_000), budget: budget) == .exceeded)
        #expect(BudgetStatus.crossed(before: Money(850_000), after: Money(900_000), budget: budget) == nil)
    }

    @Test("T-DOM-BUD-05 vượt ngân sách thì còn lại âm")
    func remaining() {
        #expect(BudgetStatus(budget: budget, spent: Money(1_200_000)).remaining == Money(-200_000))
    }
}
