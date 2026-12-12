import ChiDomain
import Foundation
import Testing

struct PayeeHistoryTests {
    @Test("BR-PAY-12 ghi chú gần nhất khác rỗng của cùng người nhận")
    func lastNote() {
        let payee = UUID()
        let other = UUID()
        let category = UUID()
        let day: TimeInterval = 86_400
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let items = [
            TransactionItem(amount: Money(1), occurredAt: start.addingTimeInterval(day), source: .qr, categoryID: category, payeeID: payee, note: "  Tiền nhà tháng 11 "),
            TransactionItem(amount: Money(1), occurredAt: start, source: .qr, categoryID: category, payeeID: payee, note: "Tiền nhà tháng 10"),
            TransactionItem(amount: Money(1), occurredAt: start.addingTimeInterval(2 * day), source: .qr, categoryID: category, payeeID: payee, note: " "),
            TransactionItem(amount: Money(1), occurredAt: start.addingTimeInterval(3 * day), source: .qr, categoryID: category, payeeID: other, note: "Bún bò")
        ]

        #expect(PayeeHistory.lastNote(payeeID: payee, in: items) == "Tiền nhà tháng 11")
        #expect(PayeeHistory.lastNote(payeeID: UUID(), in: items) == nil)
    }
}
