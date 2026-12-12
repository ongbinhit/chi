import ChiDomain
import Foundation
import Testing

/// Layouts of real receipts with made-up names and numbers: VCB Digibank light and dark, MoMo.
struct ReceiptReaderTests {
    private func line(_ text: String, x: Double = 0.08, y: Double, h: Double = 0.015) -> ReceiptLine {
        ReceiptLine(text: text, minX: x, midY: y, height: h)
    }

    /// VCB light: the amount with "VND" read into it, the value of a row returned before its label.
    private var vcbLight: [ReceiptLine] {
        [
            line("VCB Digibank", y: 0.07, h: 0.022),
            line("Giao dịch thành công!", x: 0.26, y: 0.18, h: 0.02),
            line("50,000,000WD", x: 0.25, y: 0.225, h: 0.034),
            line("16:16 Thứ Hai 23/11/2026", x: 0.31, y: 0.26),
            line("Tài khoản nhận", y: 0.34),
            line("00123", x: 0.8, y: 0.34),
            line("TRAN VAN A", x: 0.55, y: 0.392),
            line("Tên người nhận", y: 0.393),
            line("Nội dung", y: 0.52),
            line("Chuyen tien an trua", x: 0.45, y: 0.52),
            line("Phí chuyển tiền", y: 0.6),
            line("Miễn phí", x: 0.77, y: 0.6),
            line("98765432101", x: 0.68, y: 0.71),
            line("Mã giao dịch", y: 0.711)
        ]
    }

    /// MoMo: "đ" read on its own, a transaction id with "#", a phone number, a duration and points.
    private var momo: [ReceiptLine] {
        [
            line("Giao dịch thành công", x: 0.03, y: 0.15, h: 0.022),
            line("455.000", x: 0.03, y: 0.21, h: 0.04),
            line("đ", x: 0.48, y: 0.215, h: 0.025),
            line("06:50 - 11/11/2026 -", x: 0.03, y: 0.305),
            line("Mã giao dịch: #123456789012", x: 0.03, y: 0.33),
            line("Tới", y: 0.485),
            line("Nguyễn Văn B", x: 0.21, y: 0.52, h: 0.02),
            line("MoMo - 0900000000", x: 0.21, y: 0.55),
            line("Giao dịch hoàn thành chỉ trong: 1,5 giây", x: 0.16, y: 0.605),
            line("+50 Xu", x: 0.78, y: 0.78)
        ]
    }

    /// VCB dark: the status bar clock above, "VND" as a separate superscript.
    private var vcbDark: [ReceiptLine] {
        [
            line("09:34", x: 0.13, y: 0.023, h: 0.018),
            line("VCB Digibank", x: 0.04, y: 0.094, h: 0.02),
            line("Giao dịch thành công!", x: 0.28, y: 0.21, h: 0.02),
            line("455,000", x: 0.33, y: 0.251, h: 0.03),
            line("VND", x: 0.61, y: 0.242, h: 0.012),
            line("09:34 Thứ Ba 10/11/2026", x: 0.32, y: 0.289),
            line("Tài khoản nhận", y: 0.345),
            line("0123456789012", x: 0.65, y: 0.345),
            line("Mã giao dịch", y: 0.713),
            line("12345678901", x: 0.69, y: 0.713)
        ]
    }

    @Test("BR-RCP-02: số tiền là con số lớn nhất; mã giao dịch, STK, số điện thoại, giờ không được tính")
    func amountFromLayouts() {
        #expect(ReceiptReader.amount(vcbLight, modelPick: nil) == Money(50_000_000))
        #expect(ReceiptReader.amount(momo, modelPick: nil) == Money(455_000))
        #expect(ReceiptReader.amount(vcbDark, modelPick: nil) == Money(455_000))
        // A clear hero wins over a wrong model pick.
        #expect(ReceiptReader.amount(momo, modelPick: Money(50)) == Money(455_000))
    }

    @Test("BR-RCP-02: các số cùng cỡ chữ thì theo lựa chọn của model, nếu có trong ảnh; dòng phí, số dư bị loại")
    func amountTie() {
        let lines = [
            line("Số tiền", y: 0.3), line("200.000 VND", x: 0.7, y: 0.3),
            line("Tổng tiền", y: 0.35), line("250.000 VND", x: 0.7, y: 0.35),
            line("Số dư", y: 0.4), line("9.000.000 VND", x: 0.7, y: 0.4, h: 0.03),
            line("Phí giao dịch", y: 0.45), line("1.100đ", x: 0.7, y: 0.45, h: 0.03)
        ]
        #expect(ReceiptReader.amount(lines, modelPick: Money(250_000)) == Money(250_000))
        #expect(ReceiptReader.amount(lines, modelPick: Money(999)) == Money(200_000))
        #expect(ReceiptReader.amount(lines, modelPick: nil) == Money(200_000))
        #expect(ReceiptReader.amount([line("Mã giao dịch | 12345678901", y: 0.5)], modelPick: Money(12_345_678_901)) == nil)
    }

    @Test("BR-RCP-03: ngày và giờ cùng hàng; giờ trên thanh trạng thái bị bỏ qua")
    func time() {
        #expect(ReceiptReader.occurredAt(vcbLight, now: testNow) == date(2026, 11, 23, 16, 16))
        #expect(ReceiptReader.occurredAt(momo, now: testNow) == date(2026, 11, 11, 6, 50))
        #expect(ReceiptReader.occurredAt(vcbDark, now: testNow) == date(2026, 11, 10, 9, 34))
        #expect(ReceiptReader.occurredAt([line("Ngày 27/11/2026", y: 0.3)], now: testNow) == date(2026, 11, 27, 12))
        #expect(ReceiptReader.occurredAt([line("10:00 29/11/2026", y: 0.3)], now: testNow) == nil)
        #expect(ReceiptReader.occurredAt([line("10:00 31/02/2026", y: 0.3)], now: testNow) == nil)
        #expect(ReceiptReader.occurredAt(Array(vcbLight.prefix(3)), now: testNow) == nil)
    }

    @Test("Nhãn và giá trị về chung một hàng dù Vision trả giá trị trước")
    func rows() {
        let rows = ReceiptReader.rows(vcbLight)
        #expect(rows.contains("Tên người nhận | TRAN VAN A"))
        #expect(rows.contains("98765432101 | Mã giao dịch") == false)
        #expect(rows.contains("Mã giao dịch | 98765432101"))
    }

    @Test("BR-RCP-05: ghi chú là tên người nhận rồi nội dung, tối đa 200 ký tự")
    func note() {
        #expect(ReceiptReader.note(name: " TRAN VAN A ", content: "Chuyen tien an trua") == "TRAN VAN A\nChuyen tien an trua")
        #expect(ReceiptReader.note(name: nil, content: "") == nil)
        #expect(ReceiptReader.note(name: String(repeating: "a", count: 300), content: nil)?.count == 200)
    }

    @Test("BR-RCP-04: cùng số tiền trong vòng 30 phút là đã ghi")
    func duplicate() {
        let food = category("Ăn uống")
        let near = spend(455_000, food, at: date(2026, 11, 10, 9, 20))
        let nearer = spend(455_000, food, at: date(2026, 11, 10, 9, 30))
        let other = spend(450_000, food, at: date(2026, 11, 10, 9, 34))
        let moment = date(2026, 11, 10, 9, 34)
        #expect(ReceiptReader.duplicate(amount: Money(455_000), at: moment, in: [near, nearer, other]) == nearer)
        #expect(ReceiptReader.duplicate(amount: Money(455_000), at: date(2026, 11, 10, 10, 30), in: [near, nearer]) == nil)
    }
}
