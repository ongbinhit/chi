import Foundation
import SwiftData

/// Schema version 1 (docs/pd/03-data.md, 3.2). Foreign keys are plain UUIDs (PD-3-03); enums are stored as raw
/// strings so predicates can use them (PD-3-07). Records never leave this package (PD-3-06).
enum ChiSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [TransactionRecord.self, PayeeRecord.self, CategoryRecord.self, RecurringExpenseRecord.self]
    }

    @Model
    final class TransactionRecord {
        #Unique<TransactionRecord>([\.id])
        #Index<TransactionRecord>([\.occurredAt], [\.categoryID, \.occurredAt], [\.payeeID, \.occurredAt])

        var id: UUID
        var amount: Int64
        var title: String?
        var occurredAt: Date
        var sourceRaw: String
        var categoryID: UUID
        var payeeID: UUID?
        var transferContent: String?
        var note: String?
        var bankAppID: String?
        var recurringID: UUID?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID, amount: Int64, title: String?, occurredAt: Date, sourceRaw: String, categoryID: UUID, payeeID: UUID?,
             transferContent: String?, note: String?, bankAppID: String?, recurringID: UUID?, createdAt: Date, updatedAt: Date) {
            self.id = id
            self.amount = amount
            self.title = title
            self.occurredAt = occurredAt
            self.sourceRaw = sourceRaw
            self.categoryID = categoryID
            self.payeeID = payeeID
            self.transferContent = transferContent
            self.note = note
            self.bankAppID = bankAppID
            self.recurringID = recurringID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    final class PayeeRecord {
        #Unique<PayeeRecord>([\.id], [\.bankBin, \.accountNumber])

        var id: UUID
        var bankBin: String
        var accountNumber: String
        var qrName: String?
        var rememberCategory: Bool
        var defaultCategoryID: UUID?
        var lastPaidAt: Date?
        var createdAt: Date

        init(id: UUID, bankBin: String, accountNumber: String, qrName: String?, rememberCategory: Bool,
             defaultCategoryID: UUID?, lastPaidAt: Date?, createdAt: Date) {
            self.id = id
            self.bankBin = bankBin
            self.accountNumber = accountNumber
            self.qrName = qrName
            self.rememberCategory = rememberCategory
            self.defaultCategoryID = defaultCategoryID
            self.lastPaidAt = lastPaidAt
            self.createdAt = createdAt
        }
    }

    @Model
    final class CategoryRecord {
        #Unique<CategoryRecord>([\.id])
        #Index<CategoryRecord>([\.parentID, \.sortOrder])

        var id: UUID
        var name: String
        var parentID: UUID?
        var iconKey: String
        var colorKey: String
        var sortOrder: Int
        var isHidden: Bool
        var isFavorite: Bool
        var defaultKey: String?
        var createdAt: Date

        init(id: UUID, name: String, parentID: UUID?, iconKey: String, colorKey: String, sortOrder: Int,
             isHidden: Bool, isFavorite: Bool, defaultKey: String?, createdAt: Date) {
            self.id = id
            self.name = name
            self.parentID = parentID
            self.iconKey = iconKey
            self.colorKey = colorKey
            self.sortOrder = sortOrder
            self.isHidden = isHidden
            self.isFavorite = isFavorite
            self.defaultKey = defaultKey
            self.createdAt = createdAt
        }
    }

    @Model
    final class RecurringExpenseRecord {
        #Unique<RecurringExpenseRecord>([\.id])

        var id: UUID
        var title: String
        var amount: Int64
        var categoryID: UUID
        var frequencyRaw: String
        var startDate: Date
        var nextDueDate: Date
        var isActive: Bool
        var note: String?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID, title: String, amount: Int64, categoryID: UUID, frequencyRaw: String, startDate: Date,
             nextDueDate: Date, isActive: Bool, note: String?, createdAt: Date, updatedAt: Date) {
            self.id = id
            self.title = title
            self.amount = amount
            self.categoryID = categoryID
            self.frequencyRaw = frequencyRaw
            self.startDate = startDate
            self.nextDueDate = nextDueDate
            self.isActive = isActive
            self.note = note
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }
}

enum ChiMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [ChiSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

typealias TransactionRecord = ChiSchemaV1.TransactionRecord
typealias PayeeRecord = ChiSchemaV1.PayeeRecord
typealias CategoryRecord = ChiSchemaV1.CategoryRecord
typealias RecurringExpenseRecord = ChiSchemaV1.RecurringExpenseRecord
