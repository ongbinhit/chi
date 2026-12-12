import Foundation

/// BR-TXN-06: search that ignores case and Vietnamese accents and treats `đ` as `d`, so "pho" finds "Phở".
public enum SearchText {
    private static let vietnamese = Locale(identifier: "vi_VN")

    /// Lower case, no accents, `đ` → `d`, single spaces.
    public static func normalize(_ text: String) -> String {
        text.replacingOccurrences(of: "đ", with: "d")
            .replacingOccurrences(of: "Đ", with: "D")
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: vietnamese)
            .lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    /// Every word of the query must appear in at least one field. An empty query matches everything.
    public static func matches(_ query: String, fields: [String?]) -> Bool {
        matches(words: words(query), in: haystack(fields))
    }

    /// The normalized words of a query, to reuse across many rows.
    public static func words(_ query: String) -> [String] {
        normalize(query).split(separator: " ").map(String.init)
    }

    /// The normalized fields of one row joined into one string, to build once per row.
    public static func haystack(_ fields: [String?]) -> String {
        fields.compactMap { $0 }.map(normalize).joined(separator: "\n")
    }

    public static func matches(words: [String], in haystack: String) -> Bool {
        words.allSatisfy { haystack.contains($0) }
    }
}
