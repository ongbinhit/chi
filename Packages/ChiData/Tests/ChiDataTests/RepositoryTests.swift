import ChiData
import ChiDomain
import Foundation
import Testing

/// A clock tests can move.
final class TestClock: @unchecked Sendable {
    var now: Date
    init(_ now: Date) { self.now = now }
}

func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    Calendar.chi.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
}

@MainActor
func makeStack(clock: TestClock = TestClock(date(2026, 11, 28, 10)), defaults: UserDefaults? = nil) throws -> DataStack {
    let suite = defaults ?? UserDefaults(suiteName: "chi.tests.\(UUID().uuidString)") ?? .standard
    return try DataStack(inMemory: true, defaults: suite, now: { clock.now })
}

extension DataStack {
    func category(named name: String) -> CategoryItem? {
        categories.all().first { $0.name == name }
    }

    func payment(_ dong: Int64, account: String = "0123456789", name: String? = nil, category: CategoryItem, save: Bool = true, note: String? = nil) throws -> TransactionItem {
        try transactions.recordPayment(PaymentInput(
            payload: VietQRPayload(bankBin: "970436", accountNumber: account, recipientName: name),
            amount: Money(dong), categoryID: category.id, note: note, transferContent: note.flatMap(TransferContent.make), bankAppID: "VCB", savePayee: save
        ))
    }
}

@MainActor
struct RepositoryTests {
    private func repositoryError(_ body: () throws -> Void) -> RepositoryError? {
        do {
            try body()
            return nil
        } catch {
            return error as? RepositoryError
        }
    }

    @Test("T-DATA-01 lần đầu tạo 15 danh mục mặc định, cờ đã seed thì không tạo nữa")
    func seeding() throws {
        let defaults = UserDefaults(suiteName: "chi.tests.\(UUID().uuidString)") ?? .standard
        let stack = try makeStack(defaults: defaults)
        #expect(stack.categories.all().count == 15)
        #expect(stack.settings.defaultCategoriesSeeded)
        let again = try makeStack(defaults: defaults)
        #expect(again.categories.all().isEmpty)
    }

    @Test("T-DATA-02 ghi nhận thanh toán: một giao dịch và người nhận nhớ danh mục")
    func recordPayment() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let before = stack.changes.revision
        let item = try stack.payment(55_000, name: "BUN BO CO BA", category: food, note: "Bún bò")
        #expect(item.source == .qr && item.bankAppID == "VCB" && item.transferContent == "Bun bo")
        let payee = try #require(stack.payees.payee(item.payeeID))
        #expect(payee.rememberCategory && payee.defaultCategoryID == food.id && payee.qrName == "BUN BO CO BA" && payee.lastPaidAt != nil)
        #expect(stack.changes.revision == before + 1)
    }

    @Test("T-DATA-03, 14 cùng người nhận không tạo bản thứ hai, tên QR mới được cập nhật")
    func samePayee() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let first = try stack.payment(10_000, category: food)
        let second = try stack.payment(20_000, name: "TEN MOI", category: food)
        #expect(first.payeeID == second.payeeID)
        #expect(stack.payees.all().count == 1)
        #expect(stack.payees.payee(first.payeeID)?.qrName == "TEN MOI")
    }

    @Test("T-DATA-04 tắt Lưu người nhận thì giữ danh mục đã nhớ (Q15)")
    func savePayeeOff() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let coffee = try #require(stack.category(named: "Cà phê"))
        let first = try stack.payment(10_000, category: food)
        _ = try stack.payment(20_000, category: coffee, save: false)
        let payee = try #require(stack.payees.payee(first.payeeID))
        #expect(payee.rememberCategory && payee.defaultCategoryID == food.id)
    }

    @Test("T-DATA-05 ngày tương lai, số tiền 0 thì không ghi gì")
    func invalidManual() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let future = date(2026, 11, 29)
        #expect(repositoryError { try stack.transactions.addManual(ManualDraft(amount: Money(1), occurredAt: future, categoryID: food.id, note: nil)) } == .futureDate)
        #expect(repositoryError { try stack.transactions.addManual(ManualDraft(amount: .zero, occurredAt: date(2026, 11, 1), categoryID: food.id, note: nil)) } == .invalidAmount)
        #expect(stack.transactions.items(in: nil).isEmpty)
    }

    @Test("T-DATA-06 đổi danh mục giao dịch QR thì người nhận nhớ danh mục mới; tên cũ bị xóa")
    func editQRCategory() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let coffee = try #require(stack.category(named: "Cà phê"))
        let item = try stack.payment(10_000, category: food)
        let edited = try stack.transactions.update(item.id, with: TransactionEdit(amount: Money(12_000), occurredAt: item.occurredAt, categoryID: coffee.id, note: "  "))
        #expect(edited.title == nil && edited.note == nil && edited.amount == Money(12_000))
        #expect(stack.payees.payee(item.payeeID)?.defaultCategoryID == coffee.id)
    }

    @Test("T-DATA-07 xóa giao dịch QR, người nhận vẫn còn")
    func deleteKeepsPayee() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let item = try stack.payment(10_000, category: food)
        try stack.transactions.delete(item.id)
        #expect(stack.transactions.item(item.id) == nil)
        #expect(stack.payees.payee(item.payeeID) != nil)
    }

    @Test("T-DATA-08 xóa danh mục và chuyển dữ liệu sang danh mục đích")
    func deleteMoving() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let coffee = try #require(stack.category(named: "Cà phê"))
        let item = try stack.payment(10_000, category: food)
        let rent = try stack.recurring.save(RecurringDraft(title: "Ăn trưa", amount: Money(50_000), categoryID: food.id, frequency: .weekly, startDate: date(2026, 12, 1), note: nil))
        #expect(stack.categories.usage(food.id) == CategoryUsage(transactions: 1, recurring: 1, rememberingPayees: 1))
        try stack.categories.delete(food.id, movingTo: coffee.id)
        #expect(stack.categories.category(food.id) == nil)
        #expect(stack.transactions.item(item.id)?.categoryID == coffee.id)
        #expect(stack.recurring.item(rent.id)?.categoryID == coffee.id)
        #expect(stack.payees.payee(item.payeeID)?.defaultCategoryID == coffee.id)
    }

    @Test("T-DATA-09 gộp danh mục có con")
    func merge() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let source = try stack.categories.save(CategoryDraft(name: "Quán ăn", iconKey: "bag", colorKey: "3"))
        let pho = try stack.categories.save(CategoryDraft(name: "Phở", parentID: source.id, iconKey: "bag", colorKey: nil))
        let bun = try stack.categories.save(CategoryDraft(name: "Bún", parentID: source.id, iconKey: "bag", colorKey: nil))
        let targetPho = try stack.categories.save(CategoryDraft(name: "phở", parentID: food.id, iconKey: "bag", colorKey: nil))
        #expect(pho.colorKey == "3")
        let item = try stack.transactions.addManual(ManualDraft(amount: Money(45_000), occurredAt: date(2026, 11, 2), categoryID: pho.id, note: nil))

        let moved = try stack.categories.merge(source.id, into: food.id)
        #expect(moved == 1)
        #expect(stack.transactions.item(item.id)?.categoryID == targetPho.id)
        #expect(stack.categories.category(source.id) == nil && stack.categories.category(pho.id) == nil)
        #expect(stack.categories.category(bun.id)?.parentID == food.id)
    }

    @Test("T-DATA-10 thao tác bị từ chối thì dữ liệu giữ nguyên")
    func refusedWrite() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        let item = try stack.payment(10_000, category: food)
        #expect(repositoryError { try stack.categories.delete(food.id, movingTo: food.id) } == .category(.invalidTarget))
        #expect(stack.transactions.item(item.id)?.categoryID == food.id)
        #expect(stack.categories.category(food.id) != nil)
    }

    @Test("T-DATA-11 sinh chi phí định kỳ hai lần không bị trùng")
    func generateTwice() throws {
        let clock = TestClock(date(2026, 11, 28, 10))
        let stack = try makeStack(clock: clock)
        let home = try #require(stack.category(named: "Nhà cửa"))
        _ = try stack.recurring.save(RecurringDraft(title: "Tiền nhà", amount: Money(5_500_000), categoryID: home.id, frequency: .monthly, startDate: date(2026, 10, 5), note: nil))
        #expect(try stack.recurring.generateDue() == 2)
        #expect(try stack.recurring.generateDue() == 0)
        let generated = stack.transactions.items(in: nil)
        #expect(generated.map(\.occurredAt) == [date(2026, 11, 5), date(2026, 10, 5)])
        #expect(generated.allSatisfy { $0.source == .recurring && $0.title == "Tiền nhà" })
        #expect(stack.recurring.all().first?.nextDueDate == date(2026, 12, 5))
    }

    @Test("T-DATA-12 xóa chi phí định kỳ, giao dịch đã sinh vẫn còn")
    func deleteRecurring() throws {
        let stack = try makeStack()
        let home = try #require(stack.category(named: "Nhà cửa"))
        let rent = try stack.recurring.save(RecurringDraft(title: "Tiền nhà", amount: Money(5_500_000), categoryID: home.id, frequency: .monthly, startDate: date(2026, 11, 5), note: nil))
        try stack.recurring.generateDue()
        try stack.recurring.delete(rent.id)
        let left = stack.transactions.items(in: nil)
        #expect(left.count == 1 && left[0].recurringID == nil)
    }

    @Test("T-DATA-13 sao lưu rồi khôi phục ra dữ liệu giống hệt, trừ khóa ứng dụng")
    func backupRoundTrip() throws {
        let source = try makeStack()
        let food = try #require(source.category(named: "Ăn uống"))
        _ = try source.payment(55_000, name: "BUN BO", category: food, note: "Bún bò")
        source.settings.monthlyBudget = Money(20_000_000)
        source.settings.appLockEnabled = true
        let url = try source.backup.makeBackup(appVersion: "0.1.0")

        let target = try makeStack()
        let file = try target.backup.read(url)
        try target.backup.restore(file)
        #expect(Set(target.categories.all()) == Set(source.categories.all()))
        #expect(target.transactions.items(in: nil) == source.transactions.items(in: nil))
        #expect(target.payees.all() == source.payees.all())
        #expect(target.settings.monthlyBudget == Money(20_000_000))
        #expect(!target.settings.appLockEnabled)
    }

    @Test("Danh mục: tên trùng, ẩn danh mục cuối cùng, xóa danh mục có con")
    func categoryRules() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        #expect(repositoryError { try stack.categories.save(CategoryDraft(name: "ăn uống", iconKey: "bag", colorKey: "1")) } == .category(.duplicateName("ăn uống")))
        _ = try stack.categories.save(CategoryDraft(name: "Ăn sáng", parentID: food.id, iconKey: "sunrise", colorKey: nil))
        #expect(repositoryError { try stack.categories.delete(food.id) } == .category(.hasChildren("Ăn uống")))
        for category in stack.categories.children(of: nil, includeHidden: false) where category.id != food.id {
            try stack.categories.setHidden(category.id, true)
        }
        #expect(repositoryError { try stack.categories.setHidden(food.id, true) } == .category(.lastVisible))
    }

    @Test("Danh mục: kéo thả đổi thứ tự, khôi phục mặc định đưa về như cũ")
    func reorderAndRestore() throws {
        let stack = try makeStack()
        let first = stack.categories.children(of: nil, includeHidden: true).map(\.name)
        try stack.categories.move(parentID: nil, from: IndexSet(integer: 0), to: 3)
        #expect(stack.categories.children(of: nil, includeHidden: true).map(\.name).prefix(3) == ["Cà phê", "Mua sắm", "Ăn uống"])
        try stack.categories.restoreDefaults()
        #expect(stack.categories.children(of: nil, includeHidden: true).map(\.name) == first)
    }

    @Test("Gợi ý danh mục theo người nhận")
    func suggestions() throws {
        let stack = try makeStack()
        let coffee = try #require(stack.category(named: "Cà phê"))
        let item = try stack.payment(39_000, category: coffee)
        #expect(stack.categories.suggestions(payeeID: item.payeeID).first?.id == coffee.id)
    }

    @Test("Xuất CSV theo khoảng thời gian")
    func exportCSV() throws {
        let stack = try makeStack()
        let food = try #require(stack.category(named: "Ăn uống"))
        _ = try stack.payment(55_000, name: "BUN BO", category: food, note: "Bún bò")
        let november = StatsPeriod.containing(date(2026, 11, 28), kind: .month).interval
        let url = try stack.exporter.export(interval: november) { bin in
            bin == "970436" ? Bank(bin: bin, code: "VCB", shortName: "Vietcombank", name: "Vietcombank") : nil
        }
        #expect(url.lastPathComponent == "chi-giao-dich-20261101-20261130.csv")
        let text = String(decoding: try Data(contentsOf: url).dropFirst(3), as: UTF8.self)
        #expect(text.contains("BUN BO,55000,Ăn uống,,Vietcombank,0123456789,Bun bo,Bún bò"))
    }

    @Test("T-DATA-15 20.000 giao dịch: đọc một tháng và tổng hợp dưới 0,5 giây")
    func performance() throws {
        let stack = try makeStack()
        let categories = stack.categories.all()
        let start = date(2025, 11, 28)
        let items = (0 ..< 20_000).map { index in
            TransactionItem(amount: Money(Int64(10_000 + index % 500 * 1_000)), occurredAt: start.addingTimeInterval(Double(index) * 1_576),
                            source: .manual, categoryID: categories[index % categories.count].id, note: "Ghi chú \(index)")
        }
        let file = BackupFile(appVersion: "test", createdAt: date(2026, 11, 28), categories: categories, payees: [], transactions: items,
                              recurring: [], settings: stack.settings.backupSettings)
        try stack.backup.restore(file)

        let clock = ContinuousClock()
        let elapsed = clock.measure {
            let month = StatsPeriod.containing(date(2026, 11, 28), kind: .month).interval
            let monthItems = stack.transactions.items(in: month)
            _ = Insights.topLevelTotals(monthItems, categories: categories, in: month)
            _ = Insights.total(monthItems, in: month)
        }
        #expect(elapsed < .milliseconds(500), "took \(elapsed)")
    }
}
