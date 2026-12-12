import ChiDomain
import Foundation
import Testing

struct SpendingSnapshotTests {
    @Test("Bản tóm tắt cho widget: gom theo ngày và danh mục cấp 1, không có người nhận hay ghi chú")
    func make() throws {
        let food = category("Ăn uống", order: 0)
        let lunch = category("Ăn trưa", parent: food)
        let coffee = category("Cà phê", order: 1)
        var payment = spend(50_000, lunch, at: date(2026, 11, 27, 12), note: "bí mật")
        payment.payeeID = UUID()
        let items = [payment, spend(20_000, food, at: date(2026, 11, 27, 8)), spend(30_000, coffee, at: date(2026, 11, 28, 9))]

        let snapshot = SpendingSnapshot.make(items, categories: [food, lunch, coffee], now: testNow)
        #expect(snapshot.days.count == 2)
        #expect(snapshot.days[0].start == date(2026, 11, 27))
        #expect(snapshot.days[0].spending == [.init(categoryID: food.id, amount: Money(70_000))])
        #expect(snapshot.categories.map(\.name) == ["Ăn uống", "Cà phê"])

        let decoded = try JSONDecoder().decode(SpendingSnapshot.self, from: JSONEncoder().encode(snapshot))
        #expect(decoded == snapshot)
        let json = String(decoding: try JSONEncoder().encode(snapshot), as: UTF8.self)
        #expect(!json.contains("bí mật"))
    }

    @Test("Tuần này: tổng, 7 cột, trung bình theo số ngày đã qua, tỷ lệ danh mục giảm dần")
    func week() {
        let food = category("Ăn uống", order: 0)
        let coffee = category("Cà phê", order: 1)
        let items = [spend(60_000, food, at: date(2026, 11, 24, 12)), spend(40_000, coffee, at: date(2026, 11, 28, 9)), spend(99_000, food, at: date(2026, 11, 20))]
        let summary = SpendingSnapshot.make(items, categories: [food, coffee], now: testNow).summary(.week, now: testNow)

        #expect(summary.total == Money(100_000))
        #expect(summary.buckets.count == 7)
        #expect(summary.buckets[1].total == Money(60_000))
        #expect(summary.average == Money(100_000 / 6))
        #expect(summary.shares.map(\.name) == ["Ăn uống", "Cà phê"])
        #expect(summary.shares.first?.share == 0.6)
    }

    @Test("Năm nay: 12 cột; tháng này: số cột bằng số ngày")
    func monthAndYear() {
        let snapshot = SpendingSnapshot.make([], categories: [], now: testNow)
        #expect(snapshot.summary(.year, now: testNow).buckets.count == 12)
        #expect(snapshot.summary(.month, now: testNow).buckets.count == 30)
        #expect(snapshot.summary(.month, now: testNow).shares.isEmpty)
    }

    @Test("Giao dịch cũ hơn 400 ngày không vào bản tóm tắt")
    func history() {
        let food = category("Ăn uống")
        let old = spend(1, food, at: testNow.addingTimeInterval(-401 * 86_400))
        #expect(SpendingSnapshot.make([old], categories: [food], now: testNow).days.isEmpty)
    }
}
