import Foundation

/// What earlier payments to the same payee fill in on W03 (docs/sd/04-business-logic.md, BR-PAY-12).
public enum PayeeHistory {
    /// The newest non-empty note on a payment to this payee, so a repeat transfer needs no typing.
    public static func lastNote(payeeID: UUID, in transactions: [TransactionItem]) -> String? {
        transactions
            .filter { $0.payeeID == payeeID && !($0.note?.trimmed.isEmpty ?? true) }
            .max { $0.occurredAt < $1.occurredAt }?
            .note?.trimmed
    }
}
