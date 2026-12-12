import ChiDomain
import Foundation
import Testing

struct MoneyFormattingTests {
    @Test("BR-FMT-01 dấu chấm phân cách hàng nghìn, ₫ phía sau")
    func grouped() {
        #expect(Money(125_000).formatted == "125.000 ₫")
        #expect(Money(0).formatted == "0 ₫")
        #expect(Money(999).formatted == "999 ₫")
        #expect(Money(1_234_567_890).formattedNumber == "1.234.567.890")
        #expect(Money(-50_000).formatted == "-50.000 ₫")
    }

    @Test("BR-FMT-02 rút gọn trên trục biểu đồ")
    func compact() {
        #expect(Money(350_000).compact == "350k")
        #expect(Money(1_200_000).compact == "1,2tr")
        #expect(Money(2_000_000).compact == "2tr")
        #expect(Money(800).compact == "800")
    }
}

struct DisplayFormatTests {
    @Test("BR-FMT-05 che số tài khoản")
    func masked() {
        #expect(DisplayFormat.maskedAccount("0123456789") == "•••• 6789")
    }

    @Test("BR-FMT-04 thứ tự ưu tiên tên hiển thị")
    func transactionTitle() {
        let categoryID = UUID()
        let bank = Bank(bin: "970436", code: "VCB", shortName: "Vietcombank", name: "Ngân hàng TMCP Ngoại thương Việt Nam")
        var payee = PayeeItem(bankBin: "970436", accountNumber: "0123456789")
        var transaction = TransactionItem(amount: Money(10_000), occurredAt: .now, source: .qr, categoryID: categoryID)

        #expect(DisplayFormat.transactionTitle(transaction, payee: payee, bank: bank, categoryName: "Ăn uống") == "Vietcombank •••• 6789")
        payee.qrName = "BUN BO CO BA"
        #expect(DisplayFormat.transactionTitle(transaction, payee: payee, bank: bank, categoryName: "Ăn uống") == "BUN BO CO BA")
        transaction.title = "Ăn trưa"
        #expect(DisplayFormat.transactionTitle(transaction, payee: payee, bank: bank, categoryName: "Ăn uống") == "Ăn trưa")
        #expect(DisplayFormat.transactionTitle(TransactionItem(amount: Money(1), occurredAt: .now, source: .manual, categoryID: categoryID), payee: nil, bank: nil, categoryName: "Cà phê") == "Cà phê")
    }

    @Test("BR-FMT-04 khoản chi thủ công lấy dòng đầu của ghi chú, giao dịch QR vẫn lấy tên người nhận")
    func transactionTitleFromNote() {
        let categoryID = UUID()
        let manual = TransactionItem(amount: Money(20_000), occurredAt: .now, source: .manual, categoryID: categoryID, note: "  Bánh mì\nmua ở cổng trường")
        #expect(DisplayFormat.transactionTitle(manual, payee: nil, bank: nil, categoryName: "Ăn sáng") == "Bánh mì")

        let blank = TransactionItem(amount: Money(20_000), occurredAt: .now, source: .manual, categoryID: categoryID, note: " \n ")
        #expect(DisplayFormat.transactionTitle(blank, payee: nil, bank: nil, categoryName: "Ăn sáng") == "Ăn sáng")

        let payee = PayeeItem(bankBin: "970436", accountNumber: "0123456789", qrName: "BUN BO CO BA")
        let qr = TransactionItem(amount: Money(67_000), occurredAt: .now, source: .qr, categoryID: categoryID, payeeID: payee.id, note: "Ăn với Lan")
        #expect(DisplayFormat.transactionTitle(qr, payee: payee, bank: nil, categoryName: "Ăn trưa") == "BUN BO CO BA")
    }
}

struct StatsPeriodTests {
    private let calendar = Calendar.chi

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .now
    }

    @Test("BR-STAT-02 tuần bắt đầu thứ Hai")
    func weekStartsMonday() {
        let period = StatsPeriod.containing(date(2026, 11, 27), kind: .week)
        #expect(calendar.component(.weekday, from: period.interval.start) == 2)
        #expect(period.title() == "Tuần 23/11 – 29/11")
    }

    @Test("BR-STAT-02 tháng là [ngày 1, ngày 1 tháng sau)")
    func month() {
        let period = StatsPeriod.containing(date(2026, 11, 27), kind: .month)
        #expect(period.title() == "Tháng 11, 2026")
        #expect(period.contains(date(2026, 11, 1)))
        #expect(!period.contains(date(2026, 12, 1)))
        #expect(period.shifted(by: -1).title() == "Tháng 10, 2026")
    }

    @Test("BR-STAT-04 so sánh cùng kỳ khi kỳ hiện tại chưa kết thúc")
    func previousComparable() {
        let now = date(2026, 11, 27)
        let month = StatsPeriod.containing(now, kind: .month)
        let compared = month.previousComparable(now: now)
        #expect(compared.start == calendar.date(from: DateComponents(year: 2026, month: 10, day: 1)))
        #expect(compared.end == date(2026, 10, 27))

        let finished = month.shifted(by: -1)
        #expect(finished.previousComparable(now: now) == month.shifted(by: -2).interval)
    }

    @Test("Khoảng tùy chọn gồm cả ngày cuối")
    func custom() {
        let period = StatsPeriod.custom(from: date(2026, 11, 1), to: date(2026, 11, 15))
        #expect(period.contains(date(2026, 11, 15)))
        #expect(!period.contains(date(2026, 11, 16)))
        #expect(period.title() == "01/11 – 15/11/2026")
    }
}
