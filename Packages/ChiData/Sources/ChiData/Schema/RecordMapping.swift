import ChiDomain
import Foundation

// Records ↔ plain domain values (docs/pd/03-data.md, 3.3).

extension TransactionRecord {
    convenience init(_ item: TransactionItem) {
        self.init(id: item.id, amount: item.amount.dong, title: item.title, occurredAt: item.occurredAt, sourceRaw: item.source.rawValue,
                  categoryID: item.categoryID, payeeID: item.payeeID, transferContent: item.transferContent, note: item.note,
                  bankAppID: item.bankAppID, recurringID: item.recurringID, createdAt: item.createdAt, updatedAt: item.updatedAt)
    }

    var item: TransactionItem {
        let source = TransactionSource(rawValue: sourceRaw) ?? {
            DataLog.logger.error("Unknown transaction source \(self.sourceRaw, privacy: .public)")
            return .manual
        }()
        return TransactionItem(id: id, amount: Money(amount), title: title, occurredAt: occurredAt, source: source, categoryID: categoryID,
                               payeeID: payeeID, transferContent: transferContent, note: note, bankAppID: bankAppID,
                               recurringID: recurringID, createdAt: createdAt, updatedAt: updatedAt)
    }
}

extension PayeeRecord {
    convenience init(_ item: PayeeItem) {
        self.init(id: item.id, bankBin: item.bankBin, accountNumber: item.accountNumber, qrName: item.qrName, rememberCategory: item.rememberCategory,
                  defaultCategoryID: item.defaultCategoryID, lastPaidAt: item.lastPaidAt, createdAt: item.createdAt)
    }

    var item: PayeeItem {
        PayeeItem(id: id, bankBin: bankBin, accountNumber: accountNumber, qrName: qrName, rememberCategory: rememberCategory,
                  defaultCategoryID: defaultCategoryID, lastPaidAt: lastPaidAt, createdAt: createdAt)
    }
}

extension CategoryRecord {
    convenience init(_ item: CategoryItem) {
        self.init(id: item.id, name: item.name, parentID: item.parentID, iconKey: item.iconKey, colorKey: item.colorKey, sortOrder: item.sortOrder,
                  isHidden: item.isHidden, isFavorite: item.isFavorite, defaultKey: item.defaultKey, createdAt: item.createdAt)
    }

    var item: CategoryItem {
        CategoryItem(id: id, name: name, parentID: parentID, iconKey: iconKey, colorKey: colorKey, sortOrder: sortOrder,
                     isHidden: isHidden, isFavorite: isFavorite, defaultKey: defaultKey, createdAt: createdAt)
    }
}

extension RecurringExpenseRecord {
    convenience init(_ item: RecurringItem) {
        self.init(id: item.id, title: item.title, amount: item.amount.dong, categoryID: item.categoryID, frequencyRaw: item.frequency.rawValue,
                  startDate: item.startDate, nextDueDate: item.nextDueDate, isActive: item.isActive, note: item.note,
                  createdAt: item.createdAt, updatedAt: item.updatedAt)
    }

    var item: RecurringItem {
        RecurringItem(id: id, title: title, amount: Money(amount), categoryID: categoryID, frequency: Frequency(rawValue: frequencyRaw) ?? .monthly,
                      startDate: startDate, nextDueDate: nextDueDate, isActive: isActive, note: note, createdAt: createdAt, updatedAt: updatedAt)
    }
}
