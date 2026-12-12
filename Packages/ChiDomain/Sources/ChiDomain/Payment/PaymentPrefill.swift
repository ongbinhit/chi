import Foundation

/// What W03 fills in before the person types anything (docs/sd/04-business-logic.md, BR-PAY-12).
public enum PaymentPrefill {
    public static let maxNoteLength = 200

    /// The QR code's own transfer content first; without one, the payee's last note (only passed in for a saved
    /// payee); otherwise empty.
    public static func note(qrContent: String?, lastNote: String?) -> String {
        if let content = qrContent?.trimmed, !content.isEmpty {
            return String(content.prefix(maxNoteLength))
        }
        return lastNote ?? ""
    }
}
