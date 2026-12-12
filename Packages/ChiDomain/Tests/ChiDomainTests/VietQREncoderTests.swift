import ChiDomain
import Testing

/// Test data from docs/sd/04-business-logic.md, 4.1.
struct VietQREncoderTests {
    @Test("BR-QR-02 CRC-16/CCITT-FALSE theo test vector chuẩn")
    func crc() {
        #expect(VietQREncoder.crc16("123456789") == "29B1")
    }

    @Test("QR tĩnh khớp mã mẫu ở 4.1")
    func staticCode() {
        let payload = VietQREncoder.payload(bankBin: "970436", accountNumber: "0123456789", content: "Thanh toan don 123")
        #expect(payload == "00020101021138540010A00000072701240006970436011001234567890208QRIBFTTA53037045802VN62220818Thanh toan don 12363040F40")
    }

    @Test("QR động 50.000 ₫ khớp mã mẫu ở 4.1")
    func dynamicCode() {
        let payload = VietQREncoder.payload(bankBin: "970436", accountNumber: "0123456789", amount: Money(50_000), content: "Thanh toan don 123")
        #expect(payload == "00020101021238540010A00000072701240006970436011001234567890208QRIBFTTA53037045405500005802VN62220818Thanh toan don 12363048787")
    }

    @Test("Mã giao dịch chi. làm nội dung chuyển khoản")
    func chiReference() {
        let payload = VietQREncoder.payload(bankBin: "971025", accountNumber: "0912345678", amount: Money(55_000), content: "CHI7K2M9QX")
        #expect(payload.contains("62140810CHI7K2M9QX"))
        #expect(payload.hasSuffix(VietQREncoder.crc16(String(payload.dropLast(4)))))
    }
}
