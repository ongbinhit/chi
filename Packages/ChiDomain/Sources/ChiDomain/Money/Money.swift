import Foundation

/// An amount in Vietnamese đồng. Whole đồng only, never floating point (docs/sd/03-data.md, 3.2).
public struct Money: Hashable, Comparable, Sendable, Codable {
    public var dong: Int64

    public init(_ dong: Int64) {
        self.dong = dong
    }

    public static let zero = Money(0)

    /// The most digits an amount may have (docs/sd/04-business-logic.md, BR-PAY-01).
    public static let maximumDigits = 13

    public static func < (lhs: Money, rhs: Money) -> Bool { lhs.dong < rhs.dong }
    public static func + (lhs: Money, rhs: Money) -> Money { Money(lhs.dong + rhs.dong) }
    public static func - (lhs: Money, rhs: Money) -> Money { Money(lhs.dong - rhs.dong) }
}

public extension Money {
    /// BR-FMT-01: `125.000 ₫`.
    var formatted: String {
        "\(formattedNumber) ₫"
    }

    /// `125.000`, for places that show the ₫ sign separately.
    var formattedNumber: String {
        let digits = String(dong.magnitude)
        var grouped = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 {
                grouped.append(".")
            }
            grouped.append(digit)
        }
        return dong < 0 ? "-" + grouped : grouped
    }

    /// BR-FMT-02: `1,2tr` from a million, `350k` from a thousand, for chart axes and tight spaces.
    var compact: String {
        let sign = dong < 0 ? "-" : ""
        let value = Double(dong.magnitude)
        if value >= 1_000_000 {
            return sign + Self.oneDecimal(value / 1_000_000) + "tr"
        }
        if value >= 1_000 {
            return sign + Self.oneDecimal(value / 1_000) + "k"
        }
        return sign + String(dong.magnitude)
    }

    private static func oneDecimal(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() {
            return String(Int64(rounded))
        }
        return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",")
    }
}
