import ChiDomain
import Foundation
import SwiftData

/// A new or edited recurring expense from W09-06.
public struct RecurringDraft: Sendable {
    /// Nil to create.
    public var id: UUID?
    public var title: String
    public var amount: Money
    public var categoryID: UUID
    public var frequency: Frequency
    public var startDate: Date
    public var note: String?

    public init(id: UUID? = nil, title: String, amount: Money, categoryID: UUID, frequency: Frequency, startDate: Date, note: String?) {
        self.id = id
        self.title = title
        self.amount = amount
        self.categoryID = categoryID
        self.frequency = frequency
        self.startDate = startDate
        self.note = note
    }
}

/// Recurring expenses (docs/pd/03-data.md, 3.8; docs/sd/04-business-logic.md, 4.7).
@MainActor
public final class RecurringRepository {
    public static let maxTitleLength = 50
    private let store: Store

    init(store: Store) {
        self.store = store
    }

    /// Soonest due first.
    public func all() -> [RecurringItem] {
        store.fetch(FetchDescriptor<RecurringExpenseRecord>(sortBy: [SortDescriptor(\.nextDueDate), SortDescriptor(\.createdAt)])).map(\.item)
    }

    public func item(_ id: UUID) -> RecurringItem? {
        record(id)?.item
    }

    /// New: first due on the start date. Edited: a changed start date or frequency restarts the schedule from its first
    /// date not before today [Đề xuất]; otherwise the next due date stays.
    @discardableResult
    public func save(_ draft: RecurringDraft) throws(RepositoryError) -> RecurringItem {
        guard let title = draft.title.trimmedOrNil, title.count <= Self.maxTitleLength else { throw .invalidText }
        guard draft.amount.isValidAmount else { throw .invalidAmount }
        let categoryID = draft.categoryID
        guard !store.fetch(FetchDescriptor<CategoryRecord>(predicate: #Predicate { $0.id == categoryID })).isEmpty else { throw .notFound }
        let now = store.now()
        let calendar = Calendar.chi
        let start = calendar.startOfDay(for: draft.startDate)

        return try store.write {
            if let id = draft.id {
                guard let record = record(id) else { throw RepositoryError.notFound }
                let scheduleChanged = record.startDate != start || record.frequencyRaw != draft.frequency.rawValue
                record.title = title
                record.amount = draft.amount.dong
                record.categoryID = draft.categoryID
                record.frequencyRaw = draft.frequency.rawValue
                record.startDate = start
                record.note = draft.note?.trimmedOrNil
                record.updatedAt = now
                if scheduleChanged {
                    record.nextDueDate = Self.firstDue(from: start, frequency: draft.frequency, notBefore: calendar.startOfDay(for: now))
                }
                return record.item
            }
            let item = RecurringItem(title: title, amount: draft.amount, categoryID: draft.categoryID, frequency: draft.frequency,
                                     startDate: start, nextDueDate: start, note: draft.note?.trimmedOrNil, createdAt: now, updatedAt: now)
            store.context.insert(RecurringExpenseRecord(item))
            return item
        }
    }

    public func setActive(_ id: UUID, _ active: Bool) throws(RepositoryError) {
        guard let record = record(id) else { throw .notFound }
        try store.write {
            record.isActive = active
            record.updatedAt = store.now()
        }
    }

    /// DI-05: transactions it generated stay, losing the link.
    public func delete(_ id: UUID) throws(RepositoryError) {
        guard let record = record(id) else { throw .notFound }
        try store.write {
            for transaction in store.fetch(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.recurringID == id })) {
                transaction.recurringID = nil
            }
            store.context.delete(record)
        }
    }

    /// BR-REC-01..03: creates every due transaction and moves each next due date forward, all in one save, so running
    /// it twice never duplicates. Returns how many transactions were created.
    @discardableResult
    public func generateDue() throws(RepositoryError) -> Int {
        let now = store.now()
        let plans = store.all(RecurringExpenseRecord.self).map { ($0, RecurringSchedule.due($0.item, now: now)) }.filter { !$0.1.dates.isEmpty }
        guard !plans.isEmpty else { return 0 }
        return try store.write {
            var created = 0
            for (record, due) in plans {
                for day in due.dates {
                    store.context.insert(TransactionRecord(TransactionItem(
                        amount: Money(record.amount), title: record.title, occurredAt: day, source: .recurring,
                        categoryID: record.categoryID, note: record.note, recurringID: record.id, createdAt: now, updatedAt: now
                    )))
                    created += 1
                }
                record.nextDueDate = due.nextDueDate
            }
            return created
        }
    }

    private static func firstDue(from start: Date, frequency: Frequency, notBefore today: Date) -> Date {
        let anchor = Calendar.chi.component(.day, from: start)
        var date = start
        while date < today {
            date = RecurringSchedule.next(after: date, frequency: frequency, anchorDay: anchor)
        }
        return date
    }

    private func record(_ id: UUID) -> RecurringExpenseRecord? {
        store.fetch(FetchDescriptor<RecurringExpenseRecord>(predicate: #Predicate { $0.id == id })).first
    }
}
