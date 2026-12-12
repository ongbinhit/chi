import Foundation

/// BR-QR-10: the account holder's name printed beside a QR code that does not carry one (tag 59), picked from the text
/// lines recognised on the card. Returns nil rather than guess when no line looks like a name.
public enum PrintedName {
    /// Labels that introduce the name on printed QR cards, accent-free and lower case.
    static let labels = ["ten chu tai khoan", "ten chu tk", "chu tai khoan", "chu tk", "ten tai khoan", "ten tk", "account name", "account holder"]
    /// Words on QR cards that are never a person's name.
    static let stopWords = ["vietqr", "napas", "qr", "ngan hang", "bank", "chi nhanh", "tru so", "pgd", "cn", "chuyen", "nhan tien",
                            "thanh toan", "quet ma", "so tien", "noi dung", "so tk", "so tai khoan", "tmcp", "vnd"]

    /// `lines` top to bottom. `ignoring` holds texts that are not names here, such as bank names.
    public static func find(in lines: [String], ignoring: [String] = []) -> String? {
        let ignored = Set(ignoring.map(SearchText.normalize))
        for (index, line) in lines.enumerated() {
            let folded = SearchText.normalize(line)
            guard let label = labels.first(where: { folded.hasPrefix($0) }) else { continue }
            let rest = afterLabel(line, labelLength: label.count)
            if let name = name(rest, ignored: ignored, needsUppercase: false) { return name }
            if rest.isEmpty, index + 1 < lines.count, let name = name(lines[index + 1], ignored: ignored, needsUppercase: false) { return name }
        }
        return lines.lazy.compactMap { name($0, ignored: ignored, needsUppercase: true) }.first
    }

    /// The text after a label: after its colon when there is one, otherwise after the label's own characters.
    private static func afterLabel(_ line: String, labelLength: Int) -> String {
        if let colon = line.firstIndex(of: ":") {
            return String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
        }
        return String(line.dropFirst(labelLength)).trimmingCharacters(in: .whitespaces)
    }

    /// 2–6 words of letters only; printed names without a label must be in capitals, as cards print them.
    private static func name(_ text: String, ignored: Set<String>, needsUppercase: Bool) -> String? {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard (2 ... 6).contains(words.count),
              words.allSatisfy({ $0.allSatisfy(\.isLetter) }),
              !needsUppercase || text == text.uppercased()
        else { return nil }
        let folded = SearchText.normalize(text)
        let foldedWords = Set(folded.split(separator: " ").map(String.init))
        guard !ignored.contains(folded),
              !stopWords.contains(where: { $0.contains(" ") ? folded.contains($0) : foldedWords.contains($0) })
        else { return nil }
        return words.joined(separator: " ").uppercased()
    }
}
