import Foundation

/// A line of text read from a receipt screenshot and where it sits, in 0…1 of the image with the origin top left.
public struct ReceiptLine: Equatable, Sendable {
    public let text: String
    public let minX: Double
    public let midY: Double
    public let height: Double

    public init(text: String, minX: Double, midY: Double, height: Double) {
        self.text = text
        self.minX = minX
        self.midY = midY
        self.height = height
    }
}

/// Reading a bank or wallet receipt shared into chi. (BR-RCP-01..05). The amount and the time come from rules on the
/// text, never from the language model alone: the amount is the largest money figure on the screen, which holds for the
/// receipts of Vietnamese banks and wallets; the model only breaks a tie. The payee name and content are the model's.
public enum ReceiptReader {
    /// The largest figure must be this much taller than any other to win without the model.
    static let heroRatio = 1.3
    /// BR-RCP-04: an expense this close in time with the same amount is taken to be the same transfer.
    public static let duplicateWindow: TimeInterval = 30 * 60
    /// W05's note limit.
    static let noteLimit = 200

    /// The lines of each row of the screen, left to right, rows top to bottom. A label and its value share a row even
    /// when Vision returns the value first.
    static func groupedRows(_ lines: [ReceiptLine]) -> [[ReceiptLine]] {
        var rows: [[ReceiptLine]] = []
        for line in lines.sorted(by: { $0.midY < $1.midY }) {
            if let first = rows.last?.first, abs(line.midY - first.midY) <= max(line.height, first.height) / 2 {
                rows[rows.count - 1].append(line)
            } else {
                rows.append([line])
            }
        }
        return rows.map { $0.sorted { $0.minX < $1.minX } }
    }

    /// Each row as "label | value", the text handed to the language model.
    public static func rows(_ lines: [ReceiptLine]) -> [String] {
        groupedRows(lines).map { $0.map(\.text).joined(separator: " | ") }
    }

    // MARK: Amount (BR-RCP-02)

    struct Candidate: Equatable {
        let amount: Money
        let height: Double
        let midY: Double
    }

    /// Grouped figures (`455.000`, `20,000,000`) or figures with a currency sign (`50000đ`). Account numbers,
    /// transaction ids, phone numbers and times have neither, so they never count.
    private static let grouped = pattern(#"(?<![\d#.,])\d{1,3}(?:[.,]\d{3})+(?!\d)"#)
    private static let withSign = pattern(#"(?<![\d#.,])(\d+)\s*(?:VND|VNĐ|đ|₫)"#, options: .caseInsensitive)
    /// Rows about fees, balances or points hold figures that are not the amount.
    private static let excludedWords: Set<String> = ["phi", "fee", "balance", "xu", "diem"]

    static func candidates(_ lines: [ReceiptLine]) -> [Candidate] {
        groupedRows(lines).flatMap { row -> [Candidate] in
            let words = Set(SearchText.words(row.map(\.text).joined(separator: " ")))
            let rowText = SearchText.normalize(row.map(\.text).joined(separator: " "))
            guard words.isDisjoint(with: excludedWords), !rowText.contains("so du") else { return [] }
            return row.flatMap { line -> [Candidate] in
                let figures = groups(grouped, in: line.text).compactMap { $0[0] } + groups(withSign, in: line.text).compactMap { $0[1] }
                return figures.compactMap { figure in
                    let digits = figure.filter(\.isNumber)
                    guard digits.count <= Money.maximumDigits, let dong = Int64(digits), dong > 0 else { return nil }
                    return Candidate(amount: Money(dong), height: line.height, midY: line.midY)
                }
            }
        }
    }

    /// The largest figure when it clearly stands out; otherwise the model's pick if it is one of the figures read,
    /// otherwise the largest. Nil when nothing on the screen looks like an amount.
    public static func amount(_ lines: [ReceiptLine], modelPick: Money?) -> Money? {
        let sorted = candidates(lines).sorted { ($0.height, -$0.midY) > ($1.height, -$1.midY) }
        guard let top = sorted.first else { return nil }
        guard let runnerUp = sorted.first(where: { $0.amount != top.amount }), top.height < runnerUp.height * heroRatio else {
            return top.amount
        }
        if let modelPick, sorted.contains(where: { $0.amount == modelPick }) {
            return modelPick
        }
        return top.amount
    }

    // MARK: Time (BR-RCP-03)

    private static let datePattern = pattern(#"(?<!\d)(\d{1,2})[/-](\d{1,2})[/-](\d{4})(?!\d)"#)
    private static let timePattern = pattern(#"(?<!\d)(\d{1,2}):(\d{2})(?::(\d{2}))?(?!\d)"#)

    /// The first date on the screen with the time on its row (noon when there is none). The clock in the status bar
    /// sits on a row of its own, so it is never taken. Nil when there is no date or it is in the future.
    public static func occurredAt(_ lines: [ReceiptLine], now: Date, calendar: Calendar = .chi) -> Date? {
        for row in rows(lines) {
            guard let day = groups(datePattern, in: row).first else { continue }
            var components = DateComponents(year: day[3].flatMap { Int($0) }, month: day[2].flatMap { Int($0) }, day: day[1].flatMap { Int($0) }, hour: 12)
            if let time = groups(timePattern, in: row).first, let hour = time[1].flatMap({ Int($0) }),
               let minute = time[2].flatMap({ Int($0) }), hour < 24, minute < 60 {
                components.hour = hour
                components.minute = minute
                components.second = time[3].flatMap { Int($0) }
            }
            guard calendar.dateComponents([.year, .month, .day], from: calendar.date(from: components) ?? .distantFuture).day == components.day,
                  let moment = calendar.date(from: components), moment <= now.addingTimeInterval(5 * 60)
            else { return nil }
            return moment
        }
        return nil
    }

    // MARK: Patterns

    /// NSRegularExpression, since Swift's Regex has no lookbehind. The patterns are fixed, so building cannot fail.
    private static func pattern(_ text: String, options: NSRegularExpression.Options = []) -> NSRegularExpression {
        try! NSRegularExpression(pattern: text, options: options) // swiftlint:disable:this force_try
    }

    /// Every match as its groups, group 0 being the whole match; a group that did not take part is nil.
    private static func groups(_ regex: NSRegularExpression, in text: String) -> [[String?]] {
        regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { match in
            (0 ..< match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { String(text[$0]) } }
        }
    }

    // MARK: Recording

    /// BR-RCP-05: the payee's name first, since lists show the first line (BR-FMT-04), then the transfer content.
    public static func note(name: String?, content: String?) -> String? {
        let parts = [name, content]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        return String(parts.joined(separator: "\n").prefix(noteLimit))
    }

    /// BR-RCP-04: the expense already recorded for this transfer, the closest in time when there are several.
    public static func duplicate(amount: Money, at moment: Date, in items: [TransactionItem]) -> TransactionItem? {
        items
            .filter { $0.amount == amount && abs($0.occurredAt.timeIntervalSince(moment)) <= duplicateWindow }
            .min { abs($0.occurredAt.timeIntervalSince(moment)) < abs($1.occurredAt.timeIntervalSince(moment)) }
    }
}
