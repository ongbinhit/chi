import Foundation

// Plain values the Data layer hands to features and to domain rules (docs/sd/07-architecture.md, 7.8).
// Fields follow docs/sd/03-data.md. "Item" avoids clashing with SwiftUI.Transaction.

public struct CategoryItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    /// Nil for a top-level category. At most two levels (DI-06).
    public var parentID: UUID?
    /// An SF Symbol name from the category icon set.
    public var iconKey: String
    /// A colour asset name from the category palette.
    public var colorKey: String
    public var sortOrder: Int
    public var isHidden: Bool
    public var isFavorite: Bool
    /// Set on the categories created at first launch (3.5).
    public var defaultKey: String?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        parentID: UUID? = nil,
        iconKey: String,
        colorKey: String,
        sortOrder: Int,
        isHidden: Bool = false,
        isFavorite: Bool = false,
        defaultKey: String? = nil,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) {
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

    public var isTopLevel: Bool { parentID == nil }
}

public struct Bank: Hashable, Codable, Sendable {
    /// Six-digit bank identification number used in VietQR.
    public let bin: String
    /// NAPAS bank code, such as `VCB`. Also names the bundled logo.
    public let code: String
    public let shortName: String
    public let name: String

    public init(bin: String, code: String, shortName: String, name: String) {
        self.bin = bin
        self.code = code
        self.shortName = shortName
        self.name = name
    }
}

/// Identified by bank BIN and account number, never by name (BR-CAT-06). No alias: Q09 settled on none (PD-2-04a).
public struct PayeeItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var bankBin: String
    public var accountNumber: String
    /// Name read from the QR code (tag 59), if it had one.
    public var qrName: String?
    public var rememberCategory: Bool
    public var defaultCategoryID: UUID?
    public var lastPaidAt: Date?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        bankBin: String,
        accountNumber: String,
        qrName: String? = nil,
        rememberCategory: Bool = false,
        defaultCategoryID: UUID? = nil,
        lastPaidAt: Date? = nil,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) {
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

public struct TransactionItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var amount: Money
    public var title: String?
    public var occurredAt: Date
    public var source: TransactionSource
    public var categoryID: UUID
    public var payeeID: UUID?
    /// Sent to the bank as transfer content (BR-PAY-11).
    public var transferContent: String?
    public var note: String?
    /// The bank app opened for a QR payment, e.g. `VCB` (BR-PAY-05).
    public var bankAppID: String?
    /// The recurring expense that generated this transaction (DI-05).
    public var recurringID: UUID?
    /// Breaks ties between equal `occurredAt` (BR-TXN-07).
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        amount: Money,
        title: String? = nil,
        occurredAt: Date,
        source: TransactionSource,
        categoryID: UUID,
        payeeID: UUID? = nil,
        transferContent: String? = nil,
        note: String? = nil,
        bankAppID: String? = nil,
        recurringID: UUID? = nil,
        createdAt: Date? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.amount = amount
        self.title = title
        self.occurredAt = occurredAt
        self.source = source
        self.categoryID = categoryID
        self.payeeID = payeeID
        self.transferContent = transferContent
        self.note = note
        self.bankAppID = bankAppID
        self.recurringID = recurringID
        self.createdAt = createdAt ?? occurredAt
        self.updatedAt = updatedAt ?? createdAt ?? occurredAt
    }
}

public struct RecurringItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var amount: Money
    public var categoryID: UUID
    public var frequency: Frequency
    public var startDate: Date
    public var nextDueDate: Date
    public var isActive: Bool
    public var note: String?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        amount: Money,
        categoryID: UUID,
        frequency: Frequency,
        startDate: Date,
        nextDueDate: Date,
        isActive: Bool = true,
        note: String? = nil,
        createdAt: Date = Date(timeIntervalSince1970: 0),
        updatedAt: Date = Date(timeIntervalSince1970: 0)
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.categoryID = categoryID
        self.frequency = frequency
        self.startDate = startDate
        self.nextDueDate = nextDueDate
        self.isActive = isActive
        self.note = note
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// What a valid VietQR code says (docs/sd/04-business-logic.md, 4.1). The parser fills this in.
public struct VietQRPayload: Hashable, Sendable {
    public var bankBin: String
    public var accountNumber: String
    /// Present on dynamic codes, which fix the amount.
    public var amount: Money?
    public var recipientName: String?
    public var transferContent: String?

    public init(bankBin: String, accountNumber: String, amount: Money? = nil, recipientName: String? = nil, transferContent: String? = nil) {
        self.bankBin = bankBin
        self.accountNumber = accountNumber
        self.amount = amount
        self.recipientName = recipientName
        self.transferContent = transferContent
    }

    public var isDynamic: Bool { amount != nil }
}
