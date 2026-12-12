import ChiDomain
import SwiftUI

/// W08-01 Chi tiết danh mục — docs/sd/02-screens.md.
struct CategoryInsightsScreen: View {
    let categoryID: UUID
    let period: StatsPeriod

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        // BR-STAT-06, 09 (Insights in ChiDomain).
        let rows = store.categoryTotals(in: period.interval, parent: categoryID)
        let total = store.total(in: period.interval, categories: [categoryID])
        let previous = store.total(in: period.previousComparable(now: .now), categories: [categoryID])
        let category = store.category(categoryID)

        ScrollView {
            VStack(spacing: 16) {
                Card(spacing: 6) {
                    HStack(spacing: 10) {
                        if let category {
                            CategoryIcon(iconKey: category.iconKey, colorKey: category.colorKey, size: 36)
                        }
                        Text(period.title())
                            .font(.app(.subheadline, weight: .semibold))
                            .foregroundStyle(Color.SubtitleText)
                    }
                    MoneyText(money: total, font: .app(size: 36, weight: .bold))
                    ChangeLabel(current: total, previous: previous)
                }

                if !rows.isEmpty {
                    Card {
                        CategoryShareChart(rows: rows, total: total)
                    }

                    Card(spacing: 0) {
                        ForEach(rows) { row in
                            Button {
                                open(row)
                            } label: {
                                CategoryTotalRow(row: row, total: total)
                            }
                            .buttonStyle(.plain)
                            if row.id != rows.last?.id {
                                Divider().padding(.vertical, 8)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .screenBackground()
        .navigationTitle(category?.name ?? "Danh mục")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func open(_ row: CategoryTotal) {
        var filter = TransactionFilter.default
        filter.period = .range(period)
        if row.isDirectParentRow {
            filter.directCategoryID = categoryID
        } else {
            filter.categoryIDs = [row.category.id]
        }
        router.push(.transactions(filter))
    }
}
