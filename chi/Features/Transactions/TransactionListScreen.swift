import ChiDomain
import SwiftUI

/// W06 Giao dịch — docs/sd/02-screens.md. The Giao dịch tab's root, or pushed onto the current tab from W01, W08 and
/// W08-01 with their filter, so the back button returns there. Each list keeps its own filter.
struct TransactionListScreen: View {
    private let isPushed: Bool

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var filter: TransactionFilter
    @State private var search = ""
    @State private var isFiltering = false
    @State private var isAdding = false
    @State private var pendingDelete: UUID?

    init(filter: TransactionFilter = .default, isPushed: Bool = false) {
        _filter = State(initialValue: filter)
        self.isPushed = isPushed
    }

    var body: some View {
        let results = store.transactions(matching: filter, search: search)
        // BR-STAT-01.
        let total = Money(results.reduce(0) { $0 + $1.item.amount.dong })
        let days = Dictionary(grouping: results) { Calendar.chi.startOfDay(for: $0.item.occurredAt) }
            .sorted { $0.key > $1.key }

        List {
            Section {
                summary(total: total, count: results.count)
            }
            .listRowBackground(Color.SecondaryBackground)

            if results.isEmpty {
                Section {
                    noResults
                }
                .listRowBackground(Color.clear)
            }

            ForEach(days, id: \.key) { day, items in
                Section {
                    ForEach(items) { display in
                        NavigationLink(value: AppRoute.transactionDetail(display.id)) {
                            TransactionRow(display: display)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDelete = display.id
                            } label: {
                                Label("Xóa", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text(DisplayFormat.dayTitle(day, now: .now))
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.SubtitleText)
                        .textCase(nil)
                }
                .listRowBackground(Color.SecondaryBackground)
            }
        }
        .chiListStyle()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Room for the tab bar, which pushed screens hide.
            Color.clear.frame(height: isPushed ? 0 : 64)
        }
        .navigationTitle("Giao dịch")
        .navigationBarTitleDisplayMode(isPushed ? .inline : .automatic)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Tìm người nhận, nội dung, ghi chú")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    isFiltering = true
                } label: {
                    Label("Bộ lọc", systemImage: filter.isDefault ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
                Button {
                    isAdding = true
                } label: {
                    Label("Thêm khoản chi", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isFiltering) {
            TransactionFilterSheet(filter: $filter)
        }
        .sheet(isPresented: $isAdding) {
            TransactionFormScreen(mode: .add)
        }
        .confirmationSheet(
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            title: LocalizedStringKey(AppConfirmation.deleteRecord.title),
            message: LocalizedStringKey(AppConfirmation.deleteRecord.message),
            destructiveTitle: LocalizedStringKey(AppConfirmation.deleteRecord.actionTitle)
        ) {
            // BR-TXN-04.
            if let pendingDelete {
                do { try store.deleteTransaction(pendingDelete) } catch { router.show(error: error) }
            }
        }
    }

    private func summary(total: Money, count: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tổng chi")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(Color.SubtitleText)
            MoneyText(money: total, font: .app(size: 32, weight: .bold))
            Text("\(count) giao dịch")
                .font(.app(.footnote))
                .foregroundStyle(Color.SubtitleText)
            FilterChips(filter: $filter)
        }
        .padding(.vertical, 6)
    }

    private var noResults: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(Color.SubtitleText)
            Text("Không có giao dịch phù hợp")
                .font(.app(.body, weight: .semibold))
                .foregroundStyle(Color.SubtitleText)
            Button("Xóa bộ lọc") {
                filter = .default
                search = ""
            }
            .buttonStyle(.chiSecondary)
            .frame(maxWidth: 200)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

/// The active parts of the filter as removable chips (W06 item 2).
private struct FilterChips: View {
    @Binding var filter: TransactionFilter
    @Environment(AppData.self) private var store

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(filter.period.title(), removable: filter.period != .thisMonth) {
                    filter.period = .thisMonth
                }
                if let id = filter.directCategoryID, let category = store.category(id) {
                    chip("\(category.name) (chung)") { filter.directCategoryID = nil }
                }
                ForEach(Array(filter.categoryIDs), id: \.self) { id in
                    if let category = store.category(id) {
                        chip(category.name) { filter.categoryIDs.remove(id) }
                    }
                }
            }
        }
    }

    @ViewBuilder private func chip(_ title: String, removable: Bool = true, remove: @escaping () -> Void) -> some View {
        if removable {
            GlassCapsuleTag(LocalizedStringKey(title), trailingAccessibilityLabel: "Bỏ lọc", trailingAction: remove)
        } else {
            Text(title)
                .font(.app(.subheadline, weight: .medium))
                .foregroundStyle(Color.PrimaryText)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Color.TertiaryBackground.opacity(0.5), in: Capsule())
        }
    }
}
