import Foundation

/// The monthly budget against this month's spending (docs/sd/04-business-logic.md, 4.6; docs/pd/02-domain.md, 2.7).
public struct BudgetStatus: Equatable, Sendable {
    /// BR-BUD-03 colours: lime, warning, danger.
    public enum Level: Sendable {
        case normal
        case warning
        case exceeded
    }

    /// A line a single write can cross (BR-BUD-03): MSG-I03 and MSG-I04.
    public enum Threshold: Sendable {
        case eightyPercent
        case exceeded
    }

    public let budget: Money
    public let spent: Money

    public init(budget: Money, spent: Money) {
        self.budget = budget
        self.spent = spent
    }

    /// BR-BUD-02. Negative when over budget ("Vượt X ₫").
    public var remaining: Money { budget - spent }

    /// Whole percent used, rounded down.
    public var percent: Int {
        guard budget.dong > 0 else { return 0 }
        return Int(spent.dong * 100 / budget.dong)
    }

    public var level: Level {
        if Self.reachedFull(spent, budget) { return .exceeded }
        if Self.reachedEighty(spent, budget) { return .warning }
        return .normal
    }

    /// The threshold a write moved spending across, if any. Crossing both at once reports only `.exceeded`.
    public static func crossed(before: Money, after: Money, budget: Money) -> Threshold? {
        guard budget.dong > 0 else { return nil }
        if !reachedFull(before, budget), reachedFull(after, budget) { return .exceeded }
        if !reachedEighty(before, budget), reachedEighty(after, budget) { return .eightyPercent }
        return nil
    }

    private static func reachedEighty(_ spent: Money, _ budget: Money) -> Bool {
        spent.dong * 10 >= budget.dong * 8
    }

    private static func reachedFull(_ spent: Money, _ budget: Money) -> Bool {
        spent.dong >= budget.dong
    }
}
