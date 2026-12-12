import Charts
import ChiDomain
import SwiftUI

/// W08 Thống kê — docs/sd/02-screens.md.
struct InsightsScreen: View {
    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var kind: StatsPeriod.Kind = .month
    @State private var period = StatsPeriod.containing(.now, kind: .month)
    @State private var isPickingRange = false

    var body: some View {
        // BR-STAT-01..07 (Insights in ChiDomain).
        let rows = store.categoryTotals(in: period.interval)
        let total = store.total(in: period.interval)
        let previous = store.total(in: period.previousComparable(now: .now))

        ScrollView {
            VStack(spacing: 16) {
                GlassSegmentedPicker(selection: $kind, options: [(.week, "Tuần"), (.month, "Tháng"), (.year, "Năm")])
                    .frame(maxWidth: .infinity)
                    .onChange(of: kind) { _, newValue in
                        guard newValue != period.kind else { return }
                        period = .containing(.now, kind: newValue)
                    }
                    // A custom range leaves no segment selected, so tapping one goes back to it.
                    .onChange(of: period.kind) { _, newValue in
                        kind = newValue
                    }

                PeriodStepper(period: $period) {
                    isPickingRange = true
                }

                if rows.isEmpty {
                    Card {
                        EmptyStateView(systemImage: "chart.pie", title: "Chưa có khoản chi nào trong kỳ này")
                            .frame(height: 220)
                    }
                } else {
                    Card(spacing: 6) {
                        Text("Tổng chi")
                            .font(.app(.subheadline, weight: .semibold))
                            .foregroundStyle(Color.SubtitleText)
                        MoneyText(money: total, font: .app(size: 36, weight: .bold))
                        ChangeLabel(current: total, previous: previous)
                    }

                    Card {
                        CategoryShareChart(rows: rows, total: total)
                    }

                    if let top = rows.first {
                        topCategory(top, total: total)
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

                    Card {
                        Text("Xu hướng")
                            .font(.app(.headline))
                            .foregroundStyle(Color.PrimaryText)
                        TrendChart(buckets: store.trend(in: period.interval))
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .tabBarSpace()
        .screenBackground()
        .navigationTitle("Thống kê")
        .sheet(isPresented: $isPickingRange) {
            RangePickerSheet(period: $period)
        }
    }

    private func topCategory(_ row: CategoryTotal, total: Money) -> some View {
        HStack(spacing: 14) {
            CategoryIcon(iconKey: row.category.iconKey, colorKey: row.category.colorKey, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text("Chi nhiều nhất")
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(Color.SubtitleText)
                Text(row.category.name)
                    .font(.app(.headline))
                    .foregroundStyle(Color.PrimaryText)
                Text("\(row.total.formatted) · \(Self.percent(row.total, of: total))")
                    .font(.app(.subheadline))
                    .foregroundStyle(Color.SubtitleText)
            }
            Spacer()
        }
        .padding(16)
        .background(CategoryPalette.color(row.category.colorKey).opacity(0.15), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func open(_ row: CategoryTotal) {
        if row.hasChildren {
            router.push(.categoryInsights(categoryID: row.category.id, period: period))
        } else {
            var filter = TransactionFilter.default
            filter.period = .range(period)
            filter.categoryIDs = [row.category.id]
            router.push(.transactions(filter))
        }
    }

    /// BR-STAT-06: whole percent, `<1%` for a sliver.
    static func percent(_ part: Money, of total: Money) -> String {
        guard total.dong > 0 else { return "0%" }
        let value = Double(part.dong) / Double(total.dong) * 100
        if value > 0, value < 1 { return "<1%" }
        return "\(Int(value.rounded()))%"
    }
}

/// ‹ Tháng 11, 2026 › — the label opens a custom range. No stepping into the future.
struct PeriodStepper: View {
    @Binding var period: StatsPeriod
    let onPickRange: () -> Void

    var body: some View {
        let next = period.shifted(by: 1)
        HStack {
            stepButton("chevron.left", label: "Kỳ trước") { period = period.shifted(by: -1) }
            Spacer()
            Button(action: onPickRange) {
                HStack(spacing: 6) {
                    Text(period.title())
                    Image(systemName: "calendar")
                        .font(.system(size: 13, weight: .semibold))
                }
                .font(.app(.headline))
                .foregroundStyle(Color.PrimaryText)
            }
            Spacer()
            stepButton("chevron.right", label: "Kỳ sau") { period = next }
                .disabled(next.interval.start > .now)
        }
        .padding(.horizontal, 6)
        .frame(height: 48)
        .background(Color.SecondaryBackground, in: Capsule())
    }

    private func stepButton(_ systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 40, height: 40)
        }
        .foregroundStyle(Color.PrimaryText)
        .accessibilityLabel(label)
    }
}

/// Donut of category shares; slices under 3% merge into "Còn lại" (W08 item 5).
struct CategoryShareChart: View {
    let rows: [CategoryTotal]
    let total: Money

    private struct Slice: Identifiable {
        let id: String
        let name: String
        let dong: Int64
        let color: Color
    }

    var body: some View {
        let slices = makeSlices()
        Chart(slices) { slice in
            SectorMark(angle: .value("Số tiền", slice.dong), innerRadius: .ratio(0.62), angularInset: 1.5)
                .cornerRadius(4)
                .foregroundStyle(slice.color)
        }
        .chartBackground { _ in
            VStack(spacing: 2) {
                Text("\(rows.count) danh mục")
                    .font(.app(.caption))
                    .foregroundStyle(Color.SubtitleText)
                Text(total.compact)
                    .font(.app(.title2, weight: .bold))
                    .foregroundStyle(Color.PrimaryText)
            }
        }
        .frame(height: 220)
        .accessibilityLabel("Tỷ lệ chi theo danh mục")
    }

    private func makeSlices() -> [Slice] {
        guard total.dong > 0 else { return [] }
        var slices: [Slice] = []
        var rest: Int64 = 0
        // Subcategories share their parent's colour (BR-DM-04), so repeats get lighter to stay apart.
        var uses: [String: Int] = [:]
        for row in rows {
            if Double(row.total.dong) / Double(total.dong) < 0.03 {
                rest += row.total.dong
            } else {
                let key = row.category.colorKey
                let opacity = max(0.3, 1 - 0.22 * Double(uses[key, default: 0]))
                uses[key, default: 0] += 1
                slices.append(Slice(id: row.id, name: row.displayName, dong: row.total.dong, color: CategoryPalette.color(key).opacity(opacity)))
            }
        }
        if rest > 0 {
            slices.append(Slice(id: "rest", name: "Còn lại", dong: rest, color: Color.SubtitleText.opacity(0.4)))
        }
        return slices
    }
}

struct CategoryTotalRow: View {
    let row: CategoryTotal
    let total: Money

    var body: some View {
        HStack(spacing: 12) {
            CategoryIcon(iconKey: row.category.iconKey, colorKey: row.category.colorKey)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.displayName)
                    .font(.app(.body, weight: .semibold))
                    .foregroundStyle(Color.PrimaryText)
                Text("\(row.count) giao dịch")
                    .font(.app(.subheadline))
                    .foregroundStyle(Color.SubtitleText)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                MoneyText(money: row.total)
                Text(InsightsScreen.percent(row.total, of: total))
                    .font(.app(.subheadline))
                    .foregroundStyle(Color.SubtitleText)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(row.hasChildren ? Color.PrimaryText : Color.SubtitleText.opacity(0.5))
        }
        .contentShape(Rectangle())
    }
}

/// Bars per day, or per month for long periods (BR-STAT-05).
struct TrendChart: View {
    let buckets: [(date: Date, total: Money)]

    var body: some View {
        let isMonthly = buckets.count > 1 && (Calendar.chi.dateComponents([.day], from: buckets[0].date, to: buckets[1].date).day ?? 1) > 1
        Chart(buckets, id: \.date) { bucket in
            BarMark(x: .value("Ngày", bucket.date, unit: isMonthly ? .month : .day), y: .value("Số tiền", bucket.total.dong))
                .foregroundStyle(Color.lime)
                .cornerRadius(3)
        }
        .chartYAxis {
            AxisMarks(position: .trailing) { value in
                AxisGridLine().foregroundStyle(Color.Outline)
                AxisValueLabel {
                    if let dong = value.as(Int64.self) {
                        Text(Money(dong).compact).font(.app(.caption2))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(isMonthly ? "T\(Calendar.chi.component(.month, from: date))" : DisplayFormat.dayMonth(date))
                            .font(.app(.caption2))
                    }
                }
            }
        }
        .frame(height: 170)
    }
}

/// Custom range for W08 (item 2). Opens on the period being shown, cut at today.
private struct RangePickerSheet: View {
    @Binding var period: StatsPeriod
    @Environment(\.dismiss) private var dismiss
    @State private var from: Date
    @State private var to: Date

    init(period: Binding<StatsPeriod>) {
        _period = period
        let interval = period.wrappedValue.interval
        let lastDay = Calendar.chi.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
        _from = State(initialValue: min(interval.start, .now))
        _to = State(initialValue: min(lastDay, .now))
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Từ ngày", selection: $from, in: ...Date.now, displayedComponents: .date)
                DatePicker("Đến ngày", selection: $to, in: from ... Date.now, displayedComponents: .date)
            }
            .navigationTitle("Khoảng tùy chọn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xem") {
                        period = .custom(from: from, to: to)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.height(260)])
    }
}
