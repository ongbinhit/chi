import Foundation

/// One transaction as a CSV line (BR-EXP-02).
public struct CSVRow: Equatable, Sendable {
    public var occurredAt: Date
    public var title: String
    public var amount: Money
    public var category: String
    public var subcategory: String
    public var bankName: String
    public var accountNumber: String
    public var transferContent: String
    public var note: String

    public init(occurredAt: Date, title: String, amount: Money, category: String, subcategory: String = "",
                bankName: String = "", accountNumber: String = "", transferContent: String = "", note: String = "") {
        self.occurredAt = occurredAt
        self.title = title
        self.amount = amount
        self.category = category
        self.subcategory = subcategory
        self.bankName = bankName
        self.accountNumber = accountNumber
        self.transferContent = transferContent
        self.note = note
    }
}

/// The CSV export (docs/sd/04-business-logic.md, 4.11; docs/pd/02-domain.md, 2.11).
public enum CSVExport {
    public static let header = ["Ngày giờ", "Tên", "Số tiền", "Danh mục", "Danh mục con", "Ngân hàng", "Số tài khoản", "Nội dung chuyển khoản", "Ghi chú"]

    /// BR-EXP-01: `chi-giao-dich-yyyyMMdd-yyyyMMdd.csv`.
    public static func fileName(from: Date, to: Date, calendar: Calendar = .chi) -> String {
        "chi-giao-dich-\(stamp(from, "yyyyMMdd", calendar))-\(stamp(to, "yyyyMMdd", calendar)).csv"
    }

    /// BR-EXP-01..04: UTF-8 with BOM, comma-separated, RFC 4180 quoting, CRLF line ends.
    public static func make(_ rows: [CSVRow], calendar: Calendar = .chi) -> Data {
        var lines = [header.map(escape).joined(separator: ",")]
        for row in rows {
            let fields = [
                escape(stamp(row.occurredAt, "dd/MM/yyyy HH:mm", calendar)),
                escape(row.title),
                String(row.amount.dong),   // BR-EXP-03: a plain integer Excel can add up.
                escape(row.category),
                escape(row.subcategory),
                escape(row.bankName),
                escape(row.accountNumber),
                escape(row.transferContent),
                escape(row.note)
            ]
            lines.append(fields.joined(separator: ","))
        }
        return Data([0xEF, 0xBB, 0xBF]) + Data((lines.joined(separator: "\r\n") + "\r\n").utf8)
    }

    /// BR-EXP-04 first (a leading `'` stops Excel reading a formula), then RFC 4180 quoting.
    static func escape(_ field: String) -> String {
        var value = field
        if let first = value.first, "=+-@".contains(first) {
            value = "'" + value
        }
        guard value.contains(where: { $0 == "," || $0 == "\"" || $0 == "\r" || $0 == "\n" }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
