import Foundation

/// What "Dán QR/STK" on W02 found in the pasted text (docs/sd/02-screens.md, W02; docs/pd/02-domain.md, 2.5).
public enum PastedRecipient: Equatable, Sendable {
    /// A valid VietQR code: open W03 straight away.
    case qr(VietQRPayload)
    /// Only an account number: pick the bank on C05 first.
    case accountNumber(String)

    static let accountLengths = 6 ... 19

    /// A VietQR code that parses; otherwise 6–19 digits once spaces, dots and dashes are removed; otherwise nil.
    public static func parse(_ text: String) -> PastedRecipient? {
        if let payload = try? VietQRParser.parse(text) {
            return .qr(payload)
        }
        let digits = text.filter { !$0.isWhitespace && $0 != "." && $0 != "-" }
        guard accountLengths.contains(digits.count), digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return .accountNumber(digits)
    }
}
