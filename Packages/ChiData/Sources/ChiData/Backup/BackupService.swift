import ChiDomain
import Foundation
import SwiftData

/// Backup and restore (docs/sd/04-business-logic.md, 4.10; docs/pd/03-data.md, 3.10).
@MainActor
public final class BackupService {
    private let store: Store
    private let settings: SettingsStore

    init(store: Store, settings: SettingsStore) {
        self.store = store
        self.settings = settings
    }

    /// BR-BAK-01, 02: writes the file to a protected temporary folder and returns it for the share sheet.
    public func makeBackup(appVersion: String) throws -> URL {
        let now = store.now()
        let file = BackupFile(
            appVersion: appVersion,
            createdAt: now,
            categories: store.all(CategoryRecord.self).map(\.item),
            payees: store.all(PayeeRecord.self).map(\.item),
            transactions: store.all(TransactionRecord.self).map(\.item),
            recurring: store.all(RecurringExpenseRecord.self).map(\.item),
            settings: settings.backupSettings
        )
        return try TemporaryFile.write(file.encoded(), named: BackupFile.fileName(createdAt: now))
    }

    /// BR-BAK-04, reading: decodes and checks the file so W09-08 can confirm with its date (MSG-C04).
    public func read(_ url: URL) throws(BackupError) -> BackupFile {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw .invalidFile }
        return try BackupFile.decode(data)
    }

    /// BR-BAK-04, writing: replaces every record in one save; a failure keeps the old data. App lock is untouched.
    public func restore(_ file: BackupFile) throws(RepositoryError) {
        try store.write {
            for record in store.all(TransactionRecord.self) { store.context.delete(record) }
            for record in store.all(PayeeRecord.self) { store.context.delete(record) }
            for record in store.all(RecurringExpenseRecord.self) { store.context.delete(record) }
            for record in store.all(CategoryRecord.self) { store.context.delete(record) }
            file.categories.forEach { store.context.insert(CategoryRecord($0)) }
            file.payees.forEach { store.context.insert(PayeeRecord($0)) }
            file.transactions.forEach { store.context.insert(TransactionRecord($0)) }
            file.recurring.forEach { store.context.insert(RecurringExpenseRecord($0)) }
        }
        settings.apply(file.settings)
        settings.defaultCategoriesSeeded = true
    }
}

/// The CSV export (docs/sd/04-business-logic.md, 4.11).
@MainActor
public final class CSVExporter {
    private let store: Store

    init(store: Store) {
        self.store = store
    }

    /// BR-EXP-02, 05. `bank` looks a BIN up in the app's bank list.
    public func export(interval: DateInterval, bank: (String) -> Bank?) throws -> URL {
        let start = interval.start
        let end = interval.end
        let transactions = store.fetch(FetchDescriptor<TransactionRecord>(
            predicate: #Predicate { $0.occurredAt >= start && $0.occurredAt < end },
            sortBy: [SortDescriptor(\.occurredAt), SortDescriptor(\.createdAt)]
        )).map(\.item)
        let categories = Dictionary(store.all(CategoryRecord.self).map { ($0.id, $0.item) }, uniquingKeysWith: { first, _ in first })
        let payees = Dictionary(store.all(PayeeRecord.self).map { ($0.id, $0.item) }, uniquingKeysWith: { first, _ in first })

        let rows = transactions.map { item -> CSVRow in
            let category = categories[item.categoryID]
            let parent = category?.parentID.flatMap { categories[$0] }
            let payee = item.payeeID.flatMap { payees[$0] }
            let payeeBank = payee.flatMap { bank($0.bankBin) }
            return CSVRow(
                occurredAt: item.occurredAt,
                title: DisplayFormat.transactionTitle(item, payee: payee, bank: payeeBank, categoryName: category?.name ?? ""),
                amount: item.amount,
                category: parent?.name ?? category?.name ?? "",
                subcategory: parent == nil ? "" : (category?.name ?? ""),
                bankName: payee.map { payeeBank?.shortName ?? "BIN \($0.bankBin)" } ?? "",
                accountNumber: payee?.accountNumber ?? "",
                transferContent: item.transferContent ?? "",
                note: item.note ?? ""
            )
        }
        let lastDay = Calendar.chi.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
        return try TemporaryFile.write(CSVExport.make(rows), named: CSVExport.fileName(from: interval.start, to: lastDay))
    }
}

enum TemporaryFile {
    /// PD-3-08: complete file protection; the share sheet reads it, the system clears the folder later.
    static func write(_ data: Data, named name: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: .atomic)
        #endif
        return url
    }
}
