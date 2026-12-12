import ChiData
import ChiDomain
import Foundation
import Observation

/// What the screens read and write, over the repositories of ChiData and the rules of ChiDomain
/// (docs/pd/05-features.md, PD-5-06). Every read touches the shared change counter, so a view showing any of this
/// redraws after any write (BR-STAT-08). Writes throw `RepositoryError`; screens turn it into a message with
/// `AppMessage(_:)`.
@MainActor
@Observable
final class AppData {
    @ObservationIgnored let stack: DataStack
    @ObservationIgnored private let now: () -> Date
    let banks: [Bank] = BankDirectory.shared.banks

    init(stack: DataStack, now: @escaping () -> Date = Date.init) {
        self.stack = stack
        self.now = now
    }

    private func track() {
        _ = stack.changes.revision
    }

    // MARK: Settings (docs/sd/03-data.md, 3.3)

    var settings: SettingsStore { stack.settings }

    var monthlyBudget: Money? {
        get { settings.monthlyBudget }
        set { settings.monthlyBudget = newValue }
    }

    /// W09-01: the bank app "Tiếp tục" opens first.
    var defaultBankBin: String {
        get { settings.defaultBankBin }
        set { settings.defaultBankBin = newValue }
    }

    var appearance: Appearance {
        get { settings.appearance }
        set { settings.appearance = newValue }
    }

    var categorySortMode: CategorySortMode {
        get { settings.categorySortMode }
        set { settings.categorySortMode = newValue }
    }

    var appLockEnabled: Bool {
        get { settings.appLockEnabled }
        set { settings.appLockEnabled = newValue }
    }

    var defaultBank: Bank? { bank(bin: defaultBankBin) }

    // MARK: Lookups

    var categories: [CategoryItem] {
        track()
        return stack.categories.all()
    }

    var recurring: [RecurringItem] {
        track()
        return stack.recurring.all()
    }

    var hasTransactions: Bool {
        track()
        return !stack.transactions.recent(limit: 1).isEmpty
    }

    func category(_ id: UUID?) -> CategoryItem? {
        track()
        return stack.categories.category(id)
    }

    func payee(_ id: UUID?) -> PayeeItem? {
        track()
        return stack.payees.payee(id)
    }

    func payee(bin: String, account: String) -> PayeeItem? {
        track()
        return stack.payees.payee(bankBin: bin, accountNumber: account)
    }

    func bank(bin: String) -> Bank? {
        BankDirectory.shared.bank(bin: bin)
    }

    func transaction(_ id: UUID) -> TransactionDisplay? {
        track()
        return stack.transactions.item(id).flatMap { displays([$0]).first }
    }

    /// BR-PAY-12: the payee's latest non-empty note.
    func lastNote(payeeID: UUID) -> String? {
        track()
        return PayeeHistory.lastNote(payeeID: payeeID, in: stack.transactions.items(payeeID: payeeID))
    }

    // MARK: Categories

    /// Siblings under `parent` (top level for nil) in the order of the sort mode (BR-DM-12). Without hidden ones, a
    /// subcategory of a hidden parent is left out too (DI-09).
    func categories(parent parentID: UUID?, includeHidden: Bool = false) -> [CategoryItem] {
        track()
        return stack.categories.children(of: parentID, includeHidden: includeHidden)
    }

    /// Siblings that are, or are not, hidden themselves (W09-03 shows the two groups apart).
    func sortedCategories(parent parentID: UUID?, hidden: Bool) -> [CategoryItem] {
        categories(parent: parentID, includeHidden: true).filter { $0.isHidden == hidden }
    }

    func hasChildren(_ id: UUID) -> Bool {
        track()
        return stack.categories.hasChildren(id)
    }

    func usage(_ id: UUID) -> CategoryUsage {
        track()
        return stack.categories.usage(id)
    }

    func transactionCount(category id: UUID) -> Int {
        usage(id).transactions
    }

    func recurringCount(category id: UUID) -> Int {
        usage(id).recurring
    }

    /// C01's suggestion group when paying a payee (BR-CAT-02, 03, BR-DM-11).
    func suggestedCategories(payeeID: UUID?) -> [CategoryItem] {
        track()
        return stack.categories.suggestions(payeeID: payeeID)
    }

    // MARK: Transactions

    /// W06: the filter's period and categories (BR-TXN-08), then the search (BR-TXN-06), newest first (BR-TXN-07).
    func transactions(matching filter: TransactionFilter, search: String = "") -> [TransactionDisplay] {
        track()
        let parents = parentMap()
        let items = stack.transactions.items(in: filter.period.interval(now: now()))
            .filter { filter.matchesCategory($0.categoryID, parentID: parents[$0.categoryID]) }
        let rows = displays(items)
        let words = SearchText.words(search)
        guard !words.isEmpty else { return rows }
        return rows.filter { row in
            SearchText.matches(words: words, in: SearchText.haystack([row.title, row.item.title, row.item.transferContent, row.item.note, row.payee?.qrName]))
        }
    }

    func recentTransactions(limit: Int = 5) -> [TransactionDisplay] {
        track()
        return displays(stack.transactions.recent(limit: limit))
    }

    /// BR-STAT-01, for every category or for `ids` and their subcategories.
    func total(in interval: DateInterval, categories ids: Set<UUID> = []) -> Money {
        track()
        return Insights.total(items(in: interval, categories: ids), in: interval)
    }

    /// BR-STAT-06, 09: top-level totals, or the subcategories of `parent` with its "(chung)" row.
    func categoryTotals(in interval: DateInterval, parent parentID: UUID? = nil) -> [CategoryTotal] {
        track()
        let items = stack.transactions.items(in: interval)
        let all = stack.categories.all()
        guard let parentID else { return Insights.topLevelTotals(items, categories: all, in: interval) }
        return Insights.childTotals(items, parentID: parentID, categories: all, in: interval)
    }

    /// BR-STAT-05: by day up to 31 days, by month beyond.
    func trend(in interval: DateInterval, categories ids: Set<UUID> = []) -> [(date: Date, total: Money)] {
        track()
        let period = StatsPeriod(kind: .custom, interval: interval)
        return Insights.trend(items(in: interval, categories: ids), period: period).map { ($0.start, $0.total) }
    }

    /// W01's trend line.
    func cumulative(in month: DateInterval, upTo end: Date) -> [(day: Int, total: Money)] {
        track()
        return Insights.cumulativeByDay(stack.transactions.items(in: month), month: month, upTo: end)
    }

    // MARK: Writing

    @discardableResult
    func addManual(_ draft: ManualDraft) throws(RepositoryError) -> TransactionItem {
        try stack.transactions.addManual(draft)
    }

    @discardableResult
    func update(_ id: UUID, with edit: TransactionEdit) throws(RepositoryError) -> TransactionItem {
        try stack.transactions.update(id, with: edit)
    }

    func deleteTransaction(_ id: UUID) throws(RepositoryError) {
        try stack.transactions.delete(id)
    }

    @discardableResult
    func recordPayment(_ input: PaymentInput) throws(RepositoryError) -> TransactionItem {
        try stack.transactions.recordPayment(input)
    }

    @discardableResult
    func save(_ draft: CategoryDraft) throws(RepositoryError) -> CategoryItem {
        try stack.categories.save(draft)
    }

    func setHidden(_ id: UUID, _ hidden: Bool) throws(RepositoryError) {
        try stack.categories.setHidden(id, hidden)
    }

    func setFavorite(_ id: UUID, _ favorite: Bool) throws(RepositoryError) {
        try stack.categories.setFavorite(id, favorite)
    }

    func deleteCategory(_ id: UUID) throws(RepositoryError) {
        try stack.categories.delete(id)
    }

    func deleteCategory(_ id: UUID, movingTo target: UUID) throws(RepositoryError) {
        try stack.categories.delete(id, movingTo: target)
    }

    @discardableResult
    func merge(_ source: UUID, into target: UUID) throws(RepositoryError) -> Int {
        try stack.categories.merge(source, into: target)
    }

    func moveCategories(parent parentID: UUID?, from offsets: IndexSet, to destination: Int) throws(RepositoryError) {
        try stack.categories.move(parentID: parentID, from: offsets, to: destination)
    }

    func restoreDefaultCategories() throws(RepositoryError) {
        try stack.categories.restoreDefaults()
    }

    @discardableResult
    func save(_ draft: RecurringDraft) throws(RepositoryError) -> RecurringItem {
        try stack.recurring.save(draft)
    }

    func setActive(_ id: UUID, _ active: Bool) throws(RepositoryError) {
        try stack.recurring.setActive(id, active)
    }

    func deleteRecurring(_ id: UUID) throws(RepositoryError) {
        try stack.recurring.delete(id)
    }

    // MARK: Helpers

    /// Rows for a list: lookups are built once, not per row.
    func displays(_ items: [TransactionItem]) -> [TransactionDisplay] {
        let categories = Dictionary(stack.categories.all().map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let payeeIDs = Set(items.compactMap(\.payeeID))
        let payees = payeeIDs.isEmpty ? [:] : Dictionary(stack.payees.all().filter { payeeIDs.contains($0.id) }.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return items.map { item in
            let category = categories[item.categoryID] ?? CategoryItem(name: "Khác", iconKey: "ellipsis.circle", colorKey: "15", sortOrder: 0)
            let payee = item.payeeID.flatMap { payees[$0] }
            let bank = payee.flatMap { BankDirectory.shared.bank(bin: $0.bankBin) }
            return TransactionDisplay(
                item: item,
                title: DisplayFormat.transactionTitle(item, payee: payee, bank: bank, categoryName: category.name),
                category: category,
                parentCategory: category.parentID.flatMap { categories[$0] },
                payee: payee,
                bank: bank
            )
        }
    }

    /// Transactions in `interval`, limited to `ids` and their subcategories when given (BR-TXN-08).
    private func items(in interval: DateInterval, categories ids: Set<UUID>) -> [TransactionItem] {
        let items = stack.transactions.items(in: interval)
        guard !ids.isEmpty else { return items }
        let parents = parentMap()
        return items.filter { ids.contains($0.categoryID) || parents[$0.categoryID].map(ids.contains) == true }
    }

    private func parentMap() -> [UUID: UUID] {
        Dictionary(stack.categories.all().compactMap { category in category.parentID.map { (category.id, $0) } }, uniquingKeysWith: { first, _ in first })
    }
}
