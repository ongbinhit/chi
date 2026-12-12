import ChiDomain
import Foundation
import SwiftData

/// A manual expense from W05 (BR-TXN-01).
public struct ManualDraft: Sendable {
    public var amount: Money
    public var occurredAt: Date
    public var categoryID: UUID
    public var note: String?

    public init(amount: Money, occurredAt: Date, categoryID: UUID, note: String?) {
        self.amount = amount
        self.occurredAt = occurredAt
        self.categoryID = categoryID
        self.note = note
    }
}

/// What W05 may change on an existing transaction (BR-TXN-03).
public typealias TransactionEdit = ManualDraft

/// A QR payment to record once the bank app opened (BR-PAY-05).
public struct PaymentInput: Sendable {
    public var payload: VietQRPayload
    public var amount: Money
    public var categoryID: UUID
    public var note: String?
    /// Already made by `TransferContent.make` (BR-PAY-11).
    public var transferContent: String?
    public var bankAppID: String
    /// The "Lưu người nhận" switch on W03.
    public var savePayee: Bool

    public init(payload: VietQRPayload, amount: Money, categoryID: UUID, note: String?, transferContent: String?, bankAppID: String, savePayee: Bool) {
        self.payload = payload
        self.amount = amount
        self.categoryID = categoryID
        self.note = note
        self.transferContent = transferContent
        self.bankAppID = bankAppID
        self.savePayee = savePayee
    }
}

/// Transactions (docs/pd/03-data.md, 3.5).
@MainActor
public final class TransactionRepository {
    private let store: Store

    init(store: Store) {
        self.store = store
    }

    // MARK: Reading

    /// Transactions in `interval` (all of them for nil), newest first (BR-TXN-07).
    public func items(in interval: DateInterval?) -> [TransactionItem] {
        var descriptor = FetchDescriptor<TransactionRecord>(sortBy: Self.newestFirst)
        if let interval {
            let start = interval.start
            let end = interval.end
            descriptor.predicate = #Predicate { $0.occurredAt >= start && $0.occurredAt < end }
        }
        return store.fetch(descriptor).map(\.item)
    }

    public func item(_ id: UUID) -> TransactionItem? {
        record(id)?.item
    }

    /// W01 item 6.
    public func recent(limit: Int) -> [TransactionItem] {
        var descriptor = FetchDescriptor<TransactionRecord>(sortBy: Self.newestFirst)
        descriptor.fetchLimit = limit
        return store.fetch(descriptor).map(\.item)
    }

    /// Payments to one payee, newest first (BR-PAY-12, BR-CAT-03).
    public func items(payeeID: UUID) -> [TransactionItem] {
        let descriptor = FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.payeeID == payeeID }, sortBy: Self.newestFirst)
        return store.fetch(descriptor).map(\.item)
    }

    // MARK: Writing

    /// BR-TXN-01, 02.
    @discardableResult
    public func addManual(_ draft: ManualDraft) throws(RepositoryError) -> TransactionItem {
        let now = store.now()
        try validate(amount: draft.amount, occurredAt: draft.occurredAt, categoryID: draft.categoryID, now: now)
        return try store.write {
            let record = TransactionRecord(TransactionItem(amount: draft.amount, occurredAt: draft.occurredAt, source: .manual,
                                                           categoryID: draft.categoryID, note: draft.note?.trimmedOrNil,
                                                           createdAt: now, updatedAt: now))
            store.context.insert(record)
            return record.item
        }
    }

    /// BR-TXN-03, BR-CAT-05. The title is cleared because W05 keeps name and note in one field (BR-FMT-04).
    @discardableResult
    public func update(_ id: UUID, with edit: TransactionEdit) throws(RepositoryError) -> TransactionItem {
        let now = store.now()
        guard let record = record(id) else { throw .notFound }
        try validate(amount: edit.amount, occurredAt: edit.occurredAt, categoryID: edit.categoryID, now: now)
        return try store.write {
            let categoryChanged = record.categoryID != edit.categoryID
            record.amount = edit.amount.dong
            record.occurredAt = edit.occurredAt
            record.categoryID = edit.categoryID
            record.note = edit.note?.trimmedOrNil
            record.title = nil
            record.updatedAt = now
            if categoryChanged, record.sourceRaw == TransactionSource.qr.rawValue,
               let payeeID = record.payeeID, let payee = payeeRecord(payeeID), payee.rememberCategory {
                payee.defaultCategoryID = edit.categoryID
            }
            return record.item
        }
    }

    /// BR-TXN-04. The payee stays, keeping its remembered category (DI-04).
    public func delete(_ id: UUID) throws(RepositoryError) {
        guard let record = record(id) else { throw .notFound }
        try store.write {
            store.context.delete(record)
        }
    }

    /// BR-PAY-05, BR-CAT-04 in one write. The payee is always kept, since DI-02 needs it and W07 and "Chuyển lại" use
    /// it (Q15); "Lưu người nhận" decides only whether it remembers the category.
    @discardableResult
    public func recordPayment(_ input: PaymentInput) throws(RepositoryError) -> TransactionItem {
        let now = store.now()
        try validate(amount: input.amount, occurredAt: now, categoryID: input.categoryID, now: now)
        return try store.write {
            let payee = payeeRecord(bankBin: input.payload.bankBin, accountNumber: input.payload.accountNumber) ?? {
                let created = PayeeRecord(PayeeItem(bankBin: input.payload.bankBin, accountNumber: input.payload.accountNumber, createdAt: now))
                store.context.insert(created)
                return created
            }()
            if let name = input.payload.recipientName {
                payee.qrName = name
            }
            payee.lastPaidAt = now
            if input.savePayee {
                payee.rememberCategory = true
                payee.defaultCategoryID = input.categoryID
            }
            let record = TransactionRecord(TransactionItem(amount: input.amount, occurredAt: now, source: .qr, categoryID: input.categoryID,
                                                           payeeID: payee.id, transferContent: input.transferContent,
                                                           note: input.note?.trimmedOrNil, bankAppID: input.bankAppID,
                                                           createdAt: now, updatedAt: now))
            store.context.insert(record)
            return record.item
        }
    }

    // MARK: Helpers

    static let newestFirst = [SortDescriptor(\TransactionRecord.occurredAt, order: .reverse), SortDescriptor(\TransactionRecord.createdAt, order: .reverse)]

    private func validate(amount: Money, occurredAt: Date, categoryID: UUID, now: Date) throws(RepositoryError) {
        guard amount.isValidAmount else { throw .invalidAmount }
        guard occurredAt <= now else { throw .futureDate }
        let descriptor = FetchDescriptor<CategoryRecord>(predicate: #Predicate { $0.id == categoryID })
        guard !store.fetch(descriptor).isEmpty else { throw .notFound }
    }

    private func record(_ id: UUID) -> TransactionRecord? {
        store.fetch(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.id == id })).first
    }

    private func payeeRecord(_ id: UUID) -> PayeeRecord? {
        store.fetch(FetchDescriptor<PayeeRecord>(predicate: #Predicate { $0.id == id })).first
    }

    private func payeeRecord(bankBin: String, accountNumber: String) -> PayeeRecord? {
        store.fetch(FetchDescriptor<PayeeRecord>(predicate: #Predicate { $0.bankBin == bankBin && $0.accountNumber == accountNumber })).first
    }
}

/// Payees, read only; payments write them (docs/pd/03-data.md, 3.7).
@MainActor
public final class PayeeRepository {
    private let store: Store

    init(store: Store) {
        self.store = store
    }

    public func payee(_ id: UUID?) -> PayeeItem? {
        guard let id else { return nil }
        return store.fetch(FetchDescriptor<PayeeRecord>(predicate: #Predicate { $0.id == id })).first?.item
    }

    /// BR-CAT-01, BR-CAT-06.
    public func payee(bankBin: String, accountNumber: String) -> PayeeItem? {
        store.fetch(FetchDescriptor<PayeeRecord>(predicate: #Predicate { $0.bankBin == bankBin && $0.accountNumber == accountNumber })).first?.item
    }

    public func all() -> [PayeeItem] {
        store.all(PayeeRecord.self).map(\.item)
    }
}
