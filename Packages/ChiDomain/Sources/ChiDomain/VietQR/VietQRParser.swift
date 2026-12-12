import Foundation

/// Why a scanned code cannot be used. Features map each case to a message (docs/pd/05-features.md, 5.1).
public enum VietQRError: Error, Equatable, Sendable {
    /// BR-QR-01, 04, 05, or an unknown service code → MSG-E02.
    case notVietQR
    /// BR-QR-02 → MSG-E03.
    case crcMismatch
    /// BR-QR-03, 06, 09 → MSG-E03.
    case malformed
    /// BR-QR-07: a transfer to a card number → MSG-E04.
    case cardNotSupported
    /// BR-QR-08 → MSG-E05.
    case unsupportedCurrency
}

/// Reads a VietQR transfer code (docs/sd/04-business-logic.md, 4.1; docs/pd/02-domain.md, 2.4).
/// The checks run in the order of BR-QR-01..09 and stop at the first failure. Nothing is guessed.
public enum VietQRParser {
    static let napasGUID = "A000000727"
    private static let maxAccountLength = 19

    public static func parse(_ text: String) throws(VietQRError) -> VietQRPayload {
        let bytes = Array(text.trimmingCharacters(in: .whitespacesAndNewlines).utf8)

        // BR-QR-01: ends with "6304" and four hex digits.
        guard bytes.count >= 8 else { throw .notVietQR }
        let checksumStart = bytes.count - 4
        let checksum = String(decoding: bytes[checksumStart...], as: UTF8.self)
        guard Array(bytes[checksumStart - 4 ..< checksumStart]) == Array("6304".utf8),
              checksum.allSatisfy(\.isHexDigit)
        else { throw .notVietQR }

        // BR-QR-02: CRC over everything up to and including "6304".
        guard VietQREncoder.crc16(bytes: bytes[..<checksumStart]).caseInsensitiveCompare(checksum) == .orderedSame else {
            throw .crcMismatch
        }

        // BR-QR-03.
        guard let fields = TLV.parse(bytes) else { throw .malformed }

        // BR-QR-04.
        guard fields.field("00")?.string == "01" else { throw .notVietQR }

        // BR-QR-05: NAPAS merchant account information.
        guard let merchant = fields.field("38").flatMap({ TLV.parse($0.value) }),
              merchant.field("00")?.string == napasGUID
        else { throw .notVietQR }

        // BR-QR-06.
        guard let beneficiary = merchant.field("01").flatMap({ TLV.parse($0.value) }),
              let bankBin = beneficiary.field("00")?.string,
              bankBin.utf8.count == 6, bankBin.allSatisfy(\.isASCIIDigit),
              let accountNumber = beneficiary.field("01")?.string,
              (1 ... maxAccountLength).contains(accountNumber.utf8.count),
              accountNumber.allSatisfy(\.isASCIIAlphanumeric)
        else { throw .malformed }

        // BR-QR-07.
        switch merchant.field("02")?.string {
        case "QRIBFTTA": break
        case "QRIBFTTC": throw .cardNotSupported
        default: throw .notVietQR
        }

        // BR-QR-08.
        guard fields.field("53")?.string == "704" else { throw .unsupportedCurrency }

        // BR-QR-09.
        var amount: Money?
        if let field = fields.field("54") {
            guard let value = wholeDong(field.string) else { throw .malformed }
            amount = Money(value)
        }

        let content = fields.field("62").flatMap { TLV.parse($0.value) }?.field("08")?.string
        return VietQRPayload(
            bankBin: bankBin,
            accountNumber: accountNumber,
            amount: amount,
            recipientName: nonEmpty(fields.field("59")?.string),
            transferContent: nonEmpty(content)
        )
    }

    /// `50000` or `50000.00`; at most 13 digits, above zero. Any non-zero fraction is an error.
    private static func wholeDong(_ text: String) -> Int64? {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard (1 ... 2).contains(parts.count),
              let whole = parts.first,
              (1 ... Money.maximumDigits).contains(whole.count),
              whole.allSatisfy(\.isASCIIDigit)
        else { return nil }
        if parts.count == 2 {
            let fraction = parts[1]
            guard (1 ... 2).contains(fraction.count), fraction.allSatisfy({ $0 == "0" }) else { return nil }
        }
        guard let value = Int64(whole), value > 0 else { return nil }
        return value
    }

    private static func nonEmpty(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
    var isASCIIAlphanumeric: Bool { isASCII && (isLetter || isNumber) }
}
