import Foundation

/// An amount typed on W03's calculator keypad, such as `55.000 + 20.000`.
/// Whole đồng only. × and ÷ come before + and −; division rounds to the nearest đồng.
public struct AmountExpression: Equatable, Sendable {
    public enum Operator: String, CaseIterable, Sendable {
        case add = "+"
        case subtract = "−"
        case multiply = "×"
        case divide = "÷"
    }

    public enum Token: Equatable, Sendable {
        case number(Int64)
        case op(Operator)
    }

    public private(set) var tokens: [Token] = []

    public init(amount: Int64? = nil) {
        if let amount, amount >= 0 {
            tokens = [.number(amount)]
        }
    }

    public var isEmpty: Bool { tokens.isEmpty }

    public var hasOperator: Bool {
        tokens.contains { if case .op = $0 { true } else { false } }
    }

    /// Adds a digit to the number being typed. Each number stops at `Money.maximumDigits` digits.
    public mutating func append(digit: Int) {
        guard (0 ... 9).contains(digit) else { return }
        if case let .number(value)? = tokens.last {
            guard String(value).count < Money.maximumDigits else { return }
            tokens[tokens.count - 1] = .number(value * 10 + Int64(digit))
        } else {
            tokens.append(.number(Int64(digit)))
        }
    }

    /// The 000 key.
    public mutating func appendTripleZero() {
        for _ in 0 ..< 3 {
            append(digit: 0)
        }
    }

    /// Ignored before any number; replaces an operator typed just before it.
    public mutating func append(_ op: Operator) {
        guard let last = tokens.last else { return }
        if case .op = last {
            tokens[tokens.count - 1] = .op(op)
        } else {
            tokens.append(.op(op))
        }
    }

    public mutating func deleteBackward() {
        guard let last = tokens.last else { return }
        switch last {
        case .op:
            tokens.removeLast()
        case let .number(value):
            if value >= 10 {
                tokens[tokens.count - 1] = .number(value / 10)
            } else {
                tokens.removeLast()
            }
        }
    }

    public mutating func clear() {
        tokens = []
    }

    /// The value, ignoring a trailing operator. Nil when empty, on division by zero, or on overflow.
    public var result: Int64? {
        var items = tokens
        if case .op = items.last {
            items.removeLast()
        }
        guard case let .number(first)? = items.first else { return nil }

        // × and ÷ first, leaving a chain of + and −.
        var sums: [(Operator, Int64)] = []
        var current = first
        var pending = Operator.add
        var index = 1
        while index + 1 < items.count {
            guard case let .op(op) = items[index], case let .number(value) = items[index + 1] else { return nil }
            switch op {
            case .multiply:
                let (product, overflow) = current.multipliedReportingOverflow(by: value)
                guard !overflow else { return nil }
                current = product
            case .divide:
                guard value != 0 else { return nil }
                let (half, overflow) = current.addingReportingOverflow(value / 2)
                guard !overflow else { return nil }
                current = half / value
            case .add, .subtract:
                sums.append((pending, current))
                pending = op
                current = value
            }
            index += 2
        }
        sums.append((pending, current))

        var total: Int64 = 0
        for (op, value) in sums {
            let (next, overflow) = op == .subtract ? total.subtractingReportingOverflow(value) : total.addingReportingOverflow(value)
            guard !overflow else { return nil }
            total = next
        }
        return total
    }

    /// The = key: replaces the expression with its result. Leaves it alone when the result is missing or negative.
    public mutating func evaluate() {
        guard let value = result, value >= 0 else { return }
        tokens = [.number(value)]
    }

    /// `55.000 + 20.000`.
    public var display: String {
        tokens.map { token in
            switch token {
            case let .number(value): Money(value).formattedNumber
            case let .op(op): op.rawValue
            }
        }
        .joined(separator: " ")
    }
}
