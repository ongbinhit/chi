import ChiDomain
import Foundation
import Testing

struct CategoryRulesTests {
    private func ruleError(_ body: () throws -> Void) -> CategoryRuleError? {
        do {
            try body()
            return nil
        } catch {
            return error as? CategoryRuleError
        }
    }

    @Test("T-DOM-CAT-01 tên được cắt khoảng trắng")
    func trimmed() throws {
        #expect(try CategoryRules.validatedName("  Ăn sáng ", parentID: nil, excluding: nil, in: []) == "Ăn sáng")
    }

    @Test("T-DOM-CAT-02 trùng tên chỉ tính trong cùng danh mục cha, không phân biệt hoa thường")
    func duplicates() {
        let food = category("Ăn uống")
        let breakfast = category("Ăn sáng", parent: food)
        let all = [food, breakfast]
        #expect(ruleError { _ = try CategoryRules.validatedName("ăn SÁNG", parentID: food.id, excluding: nil, in: all) } == .duplicateName("ăn SÁNG"))
        #expect(ruleError { _ = try CategoryRules.validatedName("Ăn sáng", parentID: nil, excluding: nil, in: all) } == nil)
        #expect(ruleError { _ = try CategoryRules.validatedName("An sang", parentID: food.id, excluding: nil, in: all) } == nil)
    }

    @Test("T-DOM-CAT-03 sửa chính nó, giữ tên")
    func selfRename() {
        let food = category("Ăn uống")
        #expect(ruleError { _ = try CategoryRules.validatedName("Ăn uống", parentID: nil, excluding: food.id, in: [food]) } == nil)
    }

    @Test("T-DOM-CAT-04 tên rỗng hoặc quá 30 ký tự")
    func lengths() {
        #expect(ruleError { _ = try CategoryRules.validatedName("   ", parentID: nil, excluding: nil, in: []) } == .emptyName)
        #expect(ruleError { _ = try CategoryRules.validatedName(String(repeating: "a", count: 31), parentID: nil, excluding: nil, in: []) } == .nameTooLong)
    }

    @Test("T-DOM-CAT-05 tối đa 2 cấp")
    func depth() {
        let food = category("Ăn uống")
        let lunch = category("Ăn trưa", parent: food)
        let coffee = category("Cà phê")
        let all = [food, lunch, coffee]
        #expect(ruleError { try CategoryRules.validateParent(lunch.id, for: coffee.id, in: all) } == .tooDeep)
        #expect(ruleError { try CategoryRules.validateParent(coffee.id, for: food.id, in: all) } == .tooDeep)
        #expect(ruleError { try CategoryRules.validateParent(food.id, for: food.id, in: all) } == .tooDeep)
        #expect(ruleError { try CategoryRules.validateParent(food.id, for: coffee.id, in: all) } == nil)
    }

    @Test("T-DOM-CAT-06 không ẩn được danh mục hiển thị cuối cùng")
    func lastVisible() {
        let food = category("Ăn uống")
        let lunch = category("Ăn trưa", parent: food)
        let other = category("Khác", hidden: true)
        #expect(ruleError { try CategoryRules.validateHide(food.id, in: [food, lunch, other]) } == .lastVisible)
        #expect(ruleError { try CategoryRules.validateHide(lunch.id, in: [food, lunch, other]) } == nil)
    }

    @Test("T-DOM-CAT-07 con của danh mục cha bị ẩn cũng bị ẩn")
    func inheritedHiding() {
        let food = category("Ăn uống", hidden: true)
        let lunch = category("Ăn trưa", parent: food)
        #expect(!CategoryRules.isVisible(lunch, in: [food, lunch]))
    }

    @Test("T-DOM-CAT-08 cách xóa")
    func deletion() throws {
        let food = category("Ăn uống")
        let lunch = category("Ăn trưa", parent: food)
        let all = [food, lunch]
        #expect(try CategoryRules.deleteDecision(lunch.id, usage: CategoryUsage(), in: all) == .confirmDelete)
        #expect(try CategoryRules.deleteDecision(lunch.id, usage: CategoryUsage(transactions: 3), in: all) == .chooseTargetOrHide)
        #expect(ruleError { _ = try CategoryRules.deleteDecision(food.id, usage: CategoryUsage(), in: all) } == .hasChildren("Ăn uống"))
    }

    @Test("T-DOM-CAT-09 gộp: con trùng tên gộp luôn, con khác chuyển sang đích")
    func mergePlan() throws {
        let source = category("Quán ăn")
        let pho = category("Phở", parent: source, order: 0)
        let bun = category("Bún", parent: source, order: 1)
        let target = category("Ăn uống")
        let targetPho = category("phở", parent: target)
        let plan = try CategoryRules.mergePlan(source: source.id, target: target.id, in: [source, pho, bun, target, targetPho])
        #expect(plan.reassign == [source.id: target.id, pho.id: targetPho.id])
        #expect(plan.reparent == [bun.id])
        #expect(plan.delete == [pho.id, source.id])
    }

    @Test("T-DOM-CAT-10 nguồn có con thì đích phải là cấp 1")
    func mergeIntoChild() {
        let source = category("Quán ăn")
        let pho = category("Phở", parent: source)
        let food = category("Ăn uống")
        let lunch = category("Ăn trưa", parent: food)
        let all = [source, pho, food, lunch]
        #expect(ruleError { _ = try CategoryRules.mergePlan(source: source.id, target: lunch.id, in: all) } == .invalidTarget)
        #expect(!CategoryRules.mergeTargets(for: source.id, in: all).contains { $0.id == lunch.id })
    }

    @Test("T-DOM-CAT-11 sắp theo tên theo thứ tự tiếng Việt")
    func vietnameseOrder() {
        let names = ["Ăn uống", "Xăng", "Đi lại", "An toàn"].enumerated().map { category($1, order: $0) }
        #expect(CategorySorter.sorted(names, mode: .name, stats: [:]).map(\.name) == ["An toàn", "Ăn uống", "Đi lại", "Xăng"])
    }

    @Test("T-DOM-CAT-12 thống kê 90 ngày, con cộng vào cha")
    func stats() {
        let food = category("Ăn uống")
        let lunch = category("Ăn trưa", parent: food)
        let old = spend(500, lunch, at: testNow.addingTimeInterval(-91 * 86_400))
        let recent = spend(100, lunch, at: testNow.addingTimeInterval(-86_400))
        let stats = CategorySorter.stats([old, recent], categories: [food, lunch], now: testNow)
        #expect(stats[lunch.id] == CategoryStats(count: 1, amount: Money(100)))
        #expect(stats[food.id] == CategoryStats(count: 1, amount: Money(100)))
    }

    @Test("T-DOM-CAT-13 không chọn sẵn danh mục ghi nhớ đã bị ẩn")
    func hiddenRemembered() {
        let hidden = category("Giặt ủi", hidden: true)
        let payee = PayeeItem(bankBin: "970436", accountNumber: "1", rememberCategory: true, defaultCategoryID: hidden.id)
        #expect(CategorySuggester.preselected(payee: payee, categories: [hidden]) == nil)
    }

    @Test("T-DOM-CAT-14 danh mục đang chọn ngoài 5 ô thì đứng đầu")
    func quickPicks() {
        let top = (0 ..< 7).map { category("Danh mục \($0)", order: $0) }
        let picks = CategorySuggester.quickPicks(suggestions: [], topLevel: top, selected: top[6])
        #expect(picks.count == 5)
        #expect(picks.first?.id == top[6].id)
    }

    @Test("Gợi ý: ghi nhớ, gần nhất, rồi yêu thích, không lặp, không danh mục ẩn")
    func suggestions() {
        let food = category("Ăn uống", order: 0, favorite: true)
        let coffee = category("Cà phê", order: 1, favorite: true)
        let hidden = category("Ẩn", order: 2, hidden: true, favorite: true)
        let payee = PayeeItem(bankBin: "970436", accountNumber: "1", rememberCategory: true, defaultCategoryID: coffee.id)
        let result = CategorySuggester.suggestions(payee: payee, lastCategoryID: coffee.id, ordered: [food, coffee, hidden])
        #expect(result.map(\.id) == [coffee.id, food.id])
    }

    @Test("T-DOM-CAT-15 khôi phục mặc định")
    func restore() throws {
        let food = CategoryItem(name: "Đồ ăn", parentID: nil, iconKey: "x", colorKey: "9", sortOrder: 5, isHidden: true, defaultKey: "food")
        let coffeeOwn = category("Cà phê", order: 1)
        let mine = category("Của tôi", order: 0)
        let steps = DefaultCategories.restorePlan(current: [food, coffeeOwn, mine])
        #expect(steps.count == 16)
        #expect(steps[0] == .reset(id: food.id, to: DefaultCategories.all[0], keepName: false, sortOrder: 0))
        #expect(steps[1] == .adopt(id: coffeeOwn.id, key: "coffee", sortOrder: 1))
        #expect(steps[2] == .create(DefaultCategories.all[2], sortOrder: 2))
        #expect(steps.last == .reorder(id: mine.id, sortOrder: 15))
    }

    @Test("Danh mục mặc định: 15 mục, khóa và màu duy nhất")
    func defaults() {
        let seed = DefaultCategories.seed(now: testNow)
        #expect(seed.count == 15)
        #expect(Set(seed.compactMap(\.defaultKey)).count == 15)
        #expect(seed.map(\.colorKey) == (1 ... 15).map(String.init))
    }
}
