import ChiDomain
import Testing

struct PaymentRulesTests {
    @Test("T-DOM-PAY-05 ghi chú lấy nội dung QR trước")
    func qrContentFirst() {
        #expect(PaymentPrefill.note(qrContent: " Thanh toan cafe ", lastNote: "x") == "Thanh toan cafe")
    }

    @Test("T-DOM-PAY-06 không có nội dung QR thì lấy ghi chú cũ, không có nữa thì rỗng")
    func fallbacks() {
        #expect(PaymentPrefill.note(qrContent: nil, lastNote: "Tiền nhà") == "Tiền nhà")
        #expect(PaymentPrefill.note(qrContent: "  ", lastNote: nil) == "")
        #expect(PaymentPrefill.note(qrContent: String(repeating: "a", count: 250), lastNote: nil).count == 200)
    }

    @Test("T-DOM-PAY-07 dán: mã VietQR, số tài khoản có khoảng trắng hoặc gạch, chữ")
    func pasted() {
        #expect(PastedRecipient.parse(VietQRParserTests.staticCode) == .qr(VietQRPayload(bankBin: "970436", accountNumber: "0123456789", transferContent: "Thanh toan don 123")))
        #expect(PastedRecipient.parse("0123 456 789") == .accountNumber("0123456789"))
        #expect(PastedRecipient.parse("012-345") == .accountNumber("012345"))
        #expect(PastedRecipient.parse("12345") == nil)
        #expect(PastedRecipient.parse("abc") == nil)
    }
}
