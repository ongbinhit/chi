import Foundation

/// Builds a VietQR payload (EMVCo TLV, NAPAS GUID A000000727) for a transfer to an account
/// (docs/sd/04-business-logic.md, 4.1). Used to hand a filled-in transfer to bank apps that can scan a QR from a photo.
public enum VietQREncoder {
    /// `amount` makes a dynamic code; `content` goes in tag 62, sub-tag 08. Content should be plain ASCII.
    public static func payload(bankBin: String, accountNumber: String, amount: Money? = nil, content: String? = nil) -> String {
        let beneficiary = tlv("00", bankBin) + tlv("01", accountNumber)
        let merchant = tlv("00", "A000000727") + tlv("01", beneficiary) + tlv("02", "QRIBFTTA")
        var payload = tlv("00", "01")
            + tlv("01", amount == nil ? "11" : "12")
            + tlv("38", merchant)
            + tlv("53", "704")
        if let amount {
            payload += tlv("54", String(amount.dong))
        }
        payload += tlv("58", "VN")
        if let content, !content.isEmpty {
            payload += tlv("62", tlv("08", content))
        }
        payload += "6304"
        return payload + crc16(payload)
    }

    /// CRC-16/CCITT-FALSE (polynomial 0x1021, initial 0xFFFF) as four upper-case hex digits (BR-QR-02).
    public static func crc16(_ text: String) -> String {
        crc16(bytes: text.utf8)
    }

    static func crc16<Bytes: Sequence<UInt8>>(bytes: Bytes) -> String {
        var crc: UInt16 = 0xFFFF
        for byte in bytes {
            crc ^= UInt16(byte) << 8
            for _ in 0 ..< 8 {
                crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x1021 : crc << 1
            }
        }
        return String(format: "%04X", crc)
    }

    private static func tlv(_ id: String, _ value: String) -> String {
        id + String(format: "%02d", value.utf8.count) + value
    }
}
