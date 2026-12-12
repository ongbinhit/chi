import Foundation

/// Settings carried in a backup; app lock stays out (BR-BAK-02).
public struct BackupSettings: Codable, Equatable, Sendable {
    public var defaultBankBin: String
    public var monthlyBudget: Money?
    public var appearance: Appearance
    public var categorySortMode: CategorySortMode

    public init(defaultBankBin: String, monthlyBudget: Money?, appearance: Appearance, categorySortMode: CategorySortMode) {
        self.defaultBankBin = defaultBankBin
        self.monthlyBudget = monthlyBudget
        self.appearance = appearance
        self.categorySortMode = categorySortMode
    }
}

public enum BackupError: Error, Equatable, Sendable {
    /// Not JSON, missing fields, or data that breaks DI-01, 02, 03, 06 → MSG-E12.
    case invalidFile
    /// Made by a newer chi. → MSG-E13.
    case newerVersion
}

/// The backup file (docs/sd/04-business-logic.md, 4.10; docs/pd/02-domain.md, 2.11).
public struct BackupFile: Codable, Equatable, Sendable {
    public static let currentFormatVersion = 1

    public var formatVersion: Int
    public var appVersion: String
    public var createdAt: Date
    public var categories: [CategoryItem]
    public var payees: [PayeeItem]
    public var transactions: [TransactionItem]
    public var recurring: [RecurringItem]
    public var settings: BackupSettings

    public init(
        appVersion: String,
        createdAt: Date,
        categories: [CategoryItem],
        payees: [PayeeItem],
        transactions: [TransactionItem],
        recurring: [RecurringItem],
        settings: BackupSettings,
        formatVersion: Int = BackupFile.currentFormatVersion
    ) {
        self.formatVersion = formatVersion
        self.appVersion = appVersion
        self.createdAt = createdAt
        self.categories = categories
        self.payees = payees
        self.transactions = transactions
        self.recurring = recurring
        self.settings = settings
    }

    /// BR-BAK-01: `chi-backup-yyyyMMdd-HHmm.json`.
    public static func fileName(createdAt: Date, calendar: Calendar = .chi) -> String {
        "chi-backup-\(stamp(createdAt, "yyyyMMdd-HHmm", calendar)).json"
    }

    /// UTF-8 JSON, keys sorted, dates in ISO 8601 with milliseconds and the +07:00 offset.
    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(isoFormatter(fractional: true).string(from: date))
        }
        return try encoder.encode(self)
    }

    /// BR-BAK-04: checks the version first, then that the content holds together.
    public static func decode(_ data: Data) throws(BackupError) -> BackupFile {
        struct Header: Decodable { let formatVersion: Int }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = isoFormatter(fractional: true).date(from: text) ?? isoFormatter(fractional: false).date(from: text) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date")
            }
            return date
        }
        guard let header = try? decoder.decode(Header.self, from: data) else { throw .invalidFile }
        guard header.formatVersion <= currentFormatVersion else { throw .newerVersion }
        guard let file = try? decoder.decode(BackupFile.self, from: data), file.isConsistent else { throw .invalidFile }
        return file
    }

    /// DI-01, 02, 03, 06: amounts above zero, QR payments with a payee, every reference resolving, two levels at most.
    var isConsistent: Bool {
        let categoryIDs = Set(categories.map(\.id))
        let payeeIDs = Set(payees.map(\.id))
        let topLevel = Set(categories.filter(\.isTopLevel).map(\.id))
        guard categoryIDs.count == categories.count, payeeIDs.count == payees.count else { return false }
        let categoriesOK = categories.allSatisfy { $0.parentID.map(topLevel.contains) ?? true }
        let payeesOK = payees.allSatisfy { $0.defaultCategoryID.map(categoryIDs.contains) ?? true }
        let transactionsOK = transactions.allSatisfy { item in
            item.amount.dong > 0
                && categoryIDs.contains(item.categoryID)
                && (item.payeeID.map(payeeIDs.contains) ?? (item.source != .qr))
        }
        let recurringOK = recurring.allSatisfy { $0.amount.dong > 0 && categoryIDs.contains($0.categoryID) }
        return categoriesOK && payeesOK && transactionsOK && recurringOK
    }
}

private func isoFormatter(fractional: Bool) -> ISO8601DateFormatter {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = fractional ? [.withInternetDateTime, .withFractionalSeconds] : [.withInternetDateTime]
    formatter.timeZone = Calendar.chi.timeZone
    return formatter
}

func stamp(_ date: Date, _ format: String, _ calendar: Calendar) -> String {
    let formatter = DateFormatter()
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = format
    return formatter.string(from: date)
}
