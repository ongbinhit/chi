import Foundation

public extension Calendar {
    /// The calendar every grouping and label uses: Asia/Ho_Chi_Minh, weeks from Monday (README, conventions).
    static let chi: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        calendar.locale = Locale(identifier: "vi_VN")
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }()
}

/// Display rules BR-FMT-03..05 (docs/sd/04-business-logic.md, 4.13).
public enum DisplayFormat {
    /// BR-FMT-03: `27/11/2026`.
    public static func date(_ date: Date, calendar: Calendar = .chi) -> String {
        formatter("dd/MM/yyyy", calendar).string(from: date)
    }

    /// BR-FMT-03: `14:05`.
    public static func time(_ date: Date, calendar: Calendar = .chi) -> String {
        formatter("HH:mm", calendar).string(from: date)
    }

    /// `14:05, 27/11/2026`.
    public static func dateTime(_ date: Date, calendar: Calendar = .chi) -> String {
        formatter("HH:mm, dd/MM/yyyy", calendar).string(from: date)
    }

    /// `24/11`.
    public static func dayMonth(_ date: Date, calendar: Calendar = .chi) -> String {
        formatter("dd/MM", calendar).string(from: date)
    }

    /// Day group headings on W06: `Hôm nay`, `Hôm qua`, `Thứ Hai, 24/11`.
    public static func dayTitle(_ date: Date, now: Date, calendar: Calendar = .chi) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return "Hôm nay"
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "Hôm qua"
        }
        return formatter("EEEE, dd/MM", calendar).string(from: date).capitalizedFirstLetter
    }

    /// BR-FMT-05: `•••• 6789`, the last four digits of an account number.
    public static func maskedAccount(_ accountNumber: String) -> String {
        "•••• " + accountNumber.suffix(4)
    }

    /// BR-FMT-05: `****6789`, the only form an account number may take in a log.
    public static func logAccount(_ accountNumber: String) -> String {
        "****" + accountNumber.suffix(4)
    }

    /// BR-FMT-06: `Ăn uống › Ăn sáng` for a subcategory, the name alone for a top-level category.
    public static func categoryPath(_ category: CategoryItem, parent: CategoryItem?) -> String {
        guard let parent else { return category.name }
        return "\(parent.name) › \(category.name)"
    }

    /// BR-FMT-04: what to call a transaction.
    /// Its own title, then the name in the QR code, then the bank and masked account for QR payments. Anything else: the first line of the note (W05 has one field for both), then the category name.
    public static func transactionTitle(
        _ transaction: TransactionItem,
        payee: PayeeItem?,
        bank: Bank?,
        categoryName: String
    ) -> String {
        if let title = transaction.title?.trimmed, !title.isEmpty {
            return title
        }
        if let payee {
            return payeeName(payee, bank: bank)
        }
        if let firstLine = transaction.note?.split(whereSeparator: \.isNewline).lazy.map({ String($0).trimmed }).first(where: { !$0.isEmpty }) {
            return firstLine
        }
        return categoryName
    }

    /// A payee's name: the name in the QR code, then the bank and masked account.
    public static func payeeName(_ payee: PayeeItem, bank: Bank?) -> String {
        if let name = payee.qrName?.trimmed, !name.isEmpty {
            return name
        }
        return "\(bank?.shortName ?? "BIN \(payee.bankBin)") \(maskedAccount(payee.accountNumber))"
    }

    // DateFormatter is expensive to make and safe to share once configured.
    nonisolated(unsafe) private static var cache: [String: DateFormatter] = [:]
    private static let lock = NSLock()

    private static func formatter(_ format: String, _ calendar: Calendar) -> DateFormatter {
        let key = "\(format)|\(calendar.timeZone.identifier)"
        lock.lock()
        defer { lock.unlock() }
        if let cached = cache[key] {
            return cached
        }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = calendar.locale ?? Locale(identifier: "vi_VN")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        cache[key] = formatter
        return formatter
    }
}

extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var capitalizedFirstLetter: String {
        prefix(1).uppercased() + dropFirst()
    }
}
