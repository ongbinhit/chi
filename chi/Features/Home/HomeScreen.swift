import Charts
import ChiDomain
import SwiftUI

/// W01 Tổng quan — docs/sd/02-screens.md.
struct HomeScreen: View {
    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var isAdding = false

    var body: some View {
        let now = Date.now
        let month = StatsPeriod.containing(now, kind: .month)

        ScrollView {
            VStack(spacing: 16) {
                if !store.hasTransactions {
                    emptyState
                } else {
                    MonthSummaryCard(month: month, now: now)
                    BudgetCard(spent: store.total(in: month.interval), budget: store.monthlyBudget) {
                        router.push(.monthlyBudget)
                    }
                    recent
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
        }
        .tabBarSpace()
        .screenBackground()
        .navigationTitle("Tổng quan")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isAdding = true
                } label: {
                    Label("Thêm khoản chi", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isAdding) {
            TransactionFormScreen(mode: .add)
        }
    }

    private var recent: some View {
        VStack(spacing: 10) {
            SectionTitle(title: "Gần đây", actionTitle: "Xem tất cả") {
                router.push(.transactions(.default))
            }
            Card(spacing: 0) {
                let items = store.recentTransactions(limit: 5)
                ForEach(items) { display in
                    Button {
                        router.push(.transactionDetail(display.id))
                    } label: {
                        TransactionRow(display: display)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if display.id != items.last?.id {
                        Divider().padding(.vertical, 8)
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        Card(spacing: 16) {
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Color.SubtitleText)
            Text("Quét VietQR để ghi nhận khoản chi đầu tiên")
                .font(.app(.title3, weight: .semibold))
                .foregroundStyle(Color.PrimaryText)
            Button("Quét QR") {
                router.isScanning = true
            }
            .buttonStyle(.chiPrimary)
        }
        .padding(.top, 40)
    }
}

/// W01 items 1–3: month total, change against the same days last month, cumulative trend.
private struct MonthSummaryCard: View {
    let month: StatsPeriod
    let now: Date

    @Environment(AppData.self) private var store

    var body: some View {
        // BR-STAT-01, 03, 04 (Insights in ChiDomain).
        let previous = month.shifted(by: -1)
        let total = store.total(in: month.interval)
        let previousTotal = store.total(in: month.previousComparable(now: now))
        let thisSeries = store.cumulative(in: month.interval, upTo: now)
        let lastSeries = store.cumulative(in: previous.interval, upTo: previous.interval.end)

        Card(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Tổng chi \(month.title().lowercased())")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(Color.SubtitleText)
                MoneyText(money: total, font: .app(size: 40, weight: .bold))
                ChangeLabel(current: total, previous: previousTotal, suffix: "so với cùng kỳ tháng trước")
            }

            Chart {
                ForEach(lastSeries, id: \.day) { point in
                    LineMark(x: .value("Ngày", point.day), y: .value("Số tiền", point.total.dong), series: .value("Tháng", "Tháng trước"))
                        .foregroundStyle(Color.SubtitleText.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                }
                ForEach(thisSeries, id: \.day) { point in
                    LineMark(x: .value("Ngày", point.day), y: .value("Số tiền", point.total.dong), series: .value("Tháng", "Tháng này"))
                        .foregroundStyle(Color.PrimaryText)
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                        .interpolationMethod(.monotone)
                }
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
            .chartXScale(domain: 1 ... 31)
            .chartXAxis {
                AxisMarks(values: [1, 10, 20]) { _ in
                    AxisValueLabel().font(.app(.caption2))
                }
            }
            .frame(height: 150)

            HStack(spacing: 16) {
                legend("Tháng này", color: .PrimaryText, dashed: false)
                legend("Tháng trước", color: .SubtitleText, dashed: true)
            }
        }
    }

    private func legend(_ title: String, color: Color, dashed: Bool) -> some View {
        HStack(spacing: 6) {
            Capsule()
                .stroke(color, style: StrokeStyle(lineWidth: 2, dash: dashed ? [3, 3] : []))
                .frame(width: 16, height: 2)
            Text(title)
                .font(.app(.caption))
                .foregroundStyle(Color.SubtitleText)
        }
    }
}

/// `▲ 12%` red when spending went up, `▼ 8%` green when it went down, `—` with nothing to compare (BR-STAT-03).
struct ChangeLabel: View {
    let current: Money
    let previous: Money
    var suffix: String = "so với kỳ trước"

    var body: some View {
        HStack(spacing: 4) {
            if previous.dong == 0 {
                Text("— \(suffix)")
                    .foregroundStyle(Color.SubtitleText)
            } else {
                let percent = Int((Double(current.dong - previous.dong) / Double(previous.dong) * 100).rounded())
                Image(systemName: percent >= 0 ? "arrow.up.right" : "arrow.down.right")
                Text("\(abs(percent))%")
                    .monospacedDigit()
                Text(suffix)
                    .foregroundStyle(Color.SubtitleText)
            }
        }
        .font(.app(.subheadline, weight: .semibold))
        .foregroundStyle(current >= previous ? Color.AlertRed : Color.IncomeGreen)
    }
}

/// W01 item 4. Tapping opens W09-02.
struct BudgetCard: View {
    let spent: Money
    let budget: Money?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Card(spacing: 10) {
                HStack {
                    Text("Ngân sách tháng")
                        .font(.app(.headline))
                        .foregroundStyle(Color.PrimaryText)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.SubtitleText)
                }
                if let budget, budget.dong > 0 {
                    let fraction = Double(spent.dong) / Double(budget.dong)
                    ProgressBar(fraction: fraction, tint: tint(fraction))
                    HStack {
                        Text("Đã dùng \(spent.formatted) / \(budget.formatted)")
                            .foregroundStyle(Color.SubtitleText)
                        Spacer()
                        Text("\(Int((fraction * 100).rounded()))%")
                            .monospacedDigit()
                            .foregroundStyle(tint(fraction))
                    }
                    .font(.app(.subheadline, weight: .medium))
                    Text(spent > budget ? "Vượt \((spent - budget).formatted)" : "Còn lại \((budget - spent).formatted)")
                        .font(.app(.body, weight: .semibold))
                        .foregroundStyle(spent > budget ? Color.AlertRed : Color.PrimaryText)
                } else {
                    Text("Đặt ngân sách để theo dõi mức chi mỗi tháng")
                        .font(.app(.subheadline))
                        .foregroundStyle(Color.SubtitleText)
                    Text("Đặt ngân sách")
                        .font(.app(.body, weight: .semibold))
                        .foregroundStyle(Color.PrimaryText)
                }
            }
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.98))
    }

    /// BR-BUD-03: under 80% lime, under 100% warning, then danger.
    private func tint(_ fraction: Double) -> Color {
        switch fraction {
        case ..<0.8: .lime
        case ..<1: .warning
        default: .AlertRed
        }
    }
}
