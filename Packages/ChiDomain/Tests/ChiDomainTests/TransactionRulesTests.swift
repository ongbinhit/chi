import ChiDomain
import Foundation
import Testing

struct TransactionRulesTests {
    @Test("T-DOM-TXN-01 tìm không phân biệt hoa thường, dấu, đ")
    func accents() {
        #expect(SearchText.matches("pho", fields: ["Phở bò"]))
        #expect(SearchText.matches("do xang", fields: ["Đổ xăng"]))
        #expect(SearchText.matches("PHO BO", fields: ["phở  bò"]))
        #expect(SearchText.matches("", fields: [nil]))
    }

    @Test("T-DOM-TXN-02 mọi từ phải khớp")
    func everyWord() {
        #expect(!SearchText.matches("pho ga", fields: ["Phở bò"]))
        #expect(SearchText.matches("pho ha", fields: ["Phở bò", "Mừng sinh nhật Hà"]))
    }

    @Test("T-DOM-TXN-03 lọc theo danh mục cha lấy cả con")
    func parentFilter() {
        let parent = UUID()
        let filter = TransactionFilter(categoryIDs: [parent])
        #expect(filter.matchesCategory(UUID(), parentID: parent))
        #expect(!filter.matchesCategory(UUID(), parentID: nil))
        #expect(TransactionFilter.default.matchesCategory(UUID(), parentID: nil))
    }

    @Test("T-DOM-TXN-04 dòng (chung) chỉ lấy giao dịch gán thẳng vào cha")
    func directFilter() {
        let parent = UUID()
        let filter = TransactionFilter(directCategoryID: parent)
        #expect(filter.matchesCategory(parent, parentID: nil))
        #expect(!filter.matchesCategory(UUID(), parentID: parent))
    }

    @Test("T-DOM-TXN-05 cùng thời điểm thì bản tạo sau đứng trước")
    func order() {
        let food = category("Ăn uống")
        let first = TransactionItem(amount: Money(1), occurredAt: testNow, source: .manual, categoryID: food.id, createdAt: testNow)
        let second = TransactionItem(amount: Money(1), occurredAt: testNow, source: .manual, categoryID: food.id, createdAt: testNow.addingTimeInterval(1))
        #expect([first, second].sorted(by: TransactionOrder.newestFirst).map(\.id) == [second.id, first.id])
    }
}
