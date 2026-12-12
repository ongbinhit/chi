import Foundation

/// BR-PAY-11: the transfer content handed to the bank, made from the note on W03.
public enum TransferContent {
    /// EMVCo's limit for Purpose of Transaction (tag 62, sub-tag 08), which VietQR follows. Banks may accept more (P02).
    public static let maxLength = 25

    /// Vietnamese letters without accents (đ → d), only ASCII letters, digits and single spaces, cut at a word so it
    /// stays within `maxLength`. Nil when nothing is left, so the code carries no content.
    public static func make(from note: String) -> String? {
        let folded = note
            .replacingOccurrences(of: "đ", with: "d")
            .replacingOccurrences(of: "Đ", with: "D")
            .folding(options: [.diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "vi_VN"))
        let kept = String(folded.unicodeScalars.map { scalar in
            scalar.isASCII && CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " "
        })
        var result = ""
        for word in kept.split(separator: " ") {
            let candidate = result.isEmpty ? String(word) : result + " " + word
            if candidate.count > maxLength {
                if result.isEmpty { result = String(word.prefix(maxLength)) }
                break
            }
            result = candidate
        }
        return result.isEmpty ? nil : result
    }
}
