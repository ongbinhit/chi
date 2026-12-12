@testable import ChiDomain
import Testing

struct VietQRParserTests {
    static let staticCode = "00020101021138540010A00000072701240006970436011001234567890208QRIBFTTA53037045802VN62220818Thanh toan don 12363040F40"
    static let dynamicCode = "00020101021238540010A00000072701240006970436011001234567890208QRIBFTTA53037045405500005802VN62220818Thanh toan don 12363048787"

    private func error(_ text: String) -> VietQRError? {
        do {
            _ = try VietQRParser.parse(text)
            return nil
        } catch {
            return error
        }
    }

    @Test("T-DOM-QR-02 mã tĩnh của SD 4.1")
    func staticCode() throws {
        let payload = try VietQRParser.parse(Self.staticCode)
        #expect(payload == VietQRPayload(bankBin: "970436", accountNumber: "0123456789", transferContent: "Thanh toan don 123"))
        #expect(!payload.isDynamic)
    }

    @Test("T-DOM-QR-03 mã động 50.000 ₫ của SD 4.1")
    func dynamicCode() throws {
        #expect(try VietQRParser.parse(Self.dynamicCode).amount == Money(50_000))
    }

    @Test("T-DOM-QR-04 CRC sai → crcMismatch")
    func wrongCRC() {
        #expect(error(String(Self.staticCode.dropLast()) + "1") == .crcMismatch)
    }

    @Test("T-DOM-QR-05 CRC viết thường vẫn đọc được")
    func lowercaseCRC() throws {
        #expect(try VietQRParser.parse(String(Self.staticCode.dropLast(4)) + "0f40").bankBin == "970436")
    }

    @Test("T-DOM-QR-06 chuỗi không phải VietQR → notVietQR", arguments: ["", "hello", "https://momo.vn/abc", "0002016304ZZZZ"])
    func notVietQR(text: String) {
        #expect(error(text) == .notVietQR)
    }

    @Test("T-DOM-QR-07 độ dài TLV sai → malformed")
    func wrongLength() {
        let code = vietQR()
        let broken = code.replacingOccurrences(of: "3854", with: "3860")
        #expect(error(withCRC(String(broken.dropLast(8)))) == .malformed)
    }

    @Test("T-DOM-QR-08 Payload Format khác 01 → notVietQR")
    func wrongFormat() {
        #expect(error(vietQR(format: "02")) == .notVietQR)
    }

    @Test("T-DOM-QR-09 GUID không phải NAPAS → notVietQR")
    func foreignGUID() {
        #expect(error(vietQR(guid: "A000000775")) == .notVietQR)
    }

    @Test("T-DOM-QR-10 BIN hoặc số tài khoản sai → malformed", arguments: [
        ("97043", "0123456789"), ("970436", ""), ("970436", "012345678901234567890")
    ])
    func badBeneficiary(bin: String, account: String) {
        #expect(error(vietQR(bin: bin, account: account)) == .malformed)
    }

    @Test("T-DOM-QR-11 chuyển đến thẻ → cardNotSupported; thiếu mã dịch vụ → notVietQR")
    func serviceCode() {
        #expect(error(vietQR(service: "QRIBFTTC")) == .cardNotSupported)
        #expect(error(vietQR(service: nil)) == .notVietQR)
    }

    @Test("T-DOM-QR-12 mã do VietQREncoder tạo đọc lại đúng", arguments: [
        (nil, nil), (Money(55_000), nil), (nil, "Tien nha"), (Money(2_000), "Thanh toan cafe")
    ] as [(Money?, String?)])
    func roundTrip(amount: Money?, content: String?) throws {
        let code = VietQREncoder.payload(bankBin: "970422", accountNumber: "056789799999", amount: amount, content: content)
        #expect(try VietQRParser.parse(code) == VietQRPayload(bankBin: "970422", accountNumber: "056789799999", amount: amount, transferContent: content))
    }

    @Test("T-DOM-QR-13 tiền tệ khác VND → unsupportedCurrency")
    func currency() {
        #expect(error(vietQR(currency: "840")) == .unsupportedCurrency)
    }

    @Test("T-DOM-QR-14 số tiền: 50000.00 được, phần lẻ, 0, quá 13 chữ số thì không")
    func amounts() throws {
        #expect(try VietQRParser.parse(vietQR(amount: "50000.00")).amount == Money(50_000))
        #expect(error(vietQR(amount: "50000.50")) == .malformed)
        #expect(error(vietQR(amount: "0")) == .malformed)
        #expect(error(vietQR(amount: "12345678901234")) == .malformed)
    }

    @Test("T-DOM-QR-15 tên người nhận ở tag 59")
    func recipientName() throws {
        #expect(try VietQRParser.parse(vietQR(name: "VO NGOC HIEN")).recipientName == "VO NGOC HIEN")
        #expect(try VietQRParser.parse(vietQR(name: "  ")).recipientName == nil)
    }

    @Test("T-DOM-QR-16 khoảng trắng và xuống dòng hai đầu")
    func surroundingWhitespace() throws {
        #expect(try VietQRParser.parse("  \n" + Self.staticCode + "\n ").accountNumber == "0123456789")
    }
}
