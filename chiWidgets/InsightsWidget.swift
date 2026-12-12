import AppIntents
import ChiDomain
import SwiftUI
import WidgetKit

// Dime's medium Insights widget (apps/dimeApp/app/ExpenditureWidget/InsightsWidget.swift, GPL v3) on chi.'s data:
// what was spent this week, month or year, a bar per day or month with the average, and the top categories.

struct InsightsWidget: Widget {
    let kind = "InsightsWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: InsightsWidgetIntent.self, provider: InsightsProvider()) { entry in
            InsightsWidgetView(entry: entry)
        }
        .configurationDisplayName("Thống kê")
        .description("Chi tiêu theo ngày và danh mục.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: Configuration

enum InsightsPeriod: String, AppEnum {
    case week
    case month
    case year

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Khoảng thời gian"
    static let caseDisplayRepresentations: [InsightsPeriod: DisplayRepresentation] = [
        .week: "Tuần này",
        .month: "Tháng này",
        .year: "Năm nay"
    ]

    var kind: StatsPeriod.Kind {
        switch self {
        case .week: .week
        case .month: .month
        case .year: .year
        }
    }

    var title: String {
        switch self {
        case .week: "Đã chi tuần này"
        case .month: "Đã chi tháng này"
        case .year: "Đã chi năm nay"
        }
    }
}

struct InsightsWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Thống kê"

    @Parameter(title: "Khoảng thời gian", default: .week)
    var period: InsightsPeriod
}

// MARK: Timeline

struct InsightsEntry: TimelineEntry {
    let date: Date
    let period: InsightsPeriod
    let summary: SpendingSummary
}

struct InsightsProvider: AppIntentTimelineProvider {
    func placeholder(in _: Context) -> InsightsEntry {
        entry(.week, at: .now, from: .stored())
    }

    func snapshot(for configuration: InsightsWidgetIntent, in _: Context) async -> InsightsEntry {
        entry(configuration.period, at: .now, from: .stored())
    }

    /// Now and the coming midnight, so today's bar and a new week, month or year show without waiting for the app.
    func timeline(for configuration: InsightsWidgetIntent, in _: Context) async -> Timeline<InsightsEntry> {
        let snapshot = SpendingSnapshot.stored()
        let now = Date.now
        let midnight = Calendar.chi.date(byAdding: .day, value: 1, to: Calendar.chi.startOfDay(for: now)) ?? now.addingTimeInterval(86_400)
        return Timeline(
            entries: [entry(configuration.period, at: now, from: snapshot), entry(configuration.period, at: midnight, from: snapshot)],
            policy: .atEnd
        )
    }

    private func entry(_ period: InsightsPeriod, at date: Date, from snapshot: SpendingSnapshot) -> InsightsEntry {
        InsightsEntry(date: date, period: period, summary: snapshot.summary(period.kind, now: date))
    }
}

// MARK: Views

/// Laid out like the Spent and Categories cards on the Insights tab.
struct InsightsWidgetView: View {
    let entry: InsightsEntry

    private var buckets: [ChartBucket] {
        let calendar = Calendar.chi
        let yearly = entry.period == .year
        return entry.summary.buckets.enumerated().map { index, bucket in
            ChartBucket(
                start: bucket.start,
                value: Double(bucket.total.dong),
                label: label(bucket.start, index: index, calendar: calendar),
                isCurrent: calendar.isDate(bucket.start, equalTo: entry.date, toGranularity: yearly ? .month : .day),
                isFuture: bucket.start > entry.date
            )
        }
    }

    /// T2…CN for a week, every seventh day for a month, 1…12 for a year.
    private func label(_ start: Date, index: Int, calendar: Calendar) -> String {
        switch entry.period {
        case .week:
            let weekday = calendar.component(.weekday, from: start)
            return weekday == 1 ? "CN" : "T\(weekday)"
        case .month:
            return index % 7 == 0 ? String(calendar.component(.day, from: start)) : ""
        case .year:
            return String(calendar.component(.month, from: start))
        }
    }

    var body: some View {
        GeometryReader { proxy in
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(entry.period.title)
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.SubtitleText)
                        .lineLimit(1)
                        .accessibilityAddTraits(.isHeader)

                    AmountText(amount: entry.summary.total)
                        .padding(.top, 2)

                    BarChart(buckets: buckets, average: entry.summary.average)
                        .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                CategoryShares(shares: entry.summary.shares)
                    .frame(width: proxy.size.width * 0.42)
                    .frame(maxHeight: .infinity)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
        .containerBackground(for: .widget) { Color.PrimaryBackground }
        .widgetURL(URL(string: "chi://insights"))
    }
}

/// `125.000 ₫`, the sign dimmed like Dime's currency symbol.
private struct AmountText: View {
    let amount: Money

    var body: some View {
        Text("\(Text(amount.formattedNumber).foregroundStyle(Color.PrimaryText))\(Text(" ₫").foregroundStyle(Color.SubtitleText))")
            .font(.app(.title2, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityLabel(amount.formatted)
    }
}

struct ChartBucket: Identifiable {
    let start: Date
    let value: Double
    let label: String
    let isCurrent: Bool
    let isFuture: Bool

    var id: Date { start }
}

/// A compact version of the Insights tab's bar chart: tracks behind every bar, today in full strength while the
/// period runs, and a dashed average with its label.
private struct BarChart: View {
    let buckets: [ChartBucket]
    let average: Money

    private let averageLabelHeight: CGFloat = 15

    private var averageValue: Double { Double(average.dong) }

    private var maxValue: Double {
        let maximum = max(buckets.map(\.value).max() ?? 0, averageValue)
        return maximum > 0 ? maximum * 1.1 : 1
    }

    private var spacing: CGFloat {
        buckets.count > 20 ? 1.5 : (buckets.count > 8 ? 3 : 6)
    }

    private var radius: CGFloat {
        buckets.count > 20 ? 1.5 : (buckets.count > 8 ? 3 : 5)
    }

    private var trackOpacity: Double {
        buckets.count > 20 ? 0.055 : 0.07
    }

    private var emphasisesCurrent: Bool {
        buckets.contains(where: \.isCurrent)
    }

    /// An average of one or two scattered days is noise, so it needs a quarter of the elapsed bars.
    private var showsAverage: Bool {
        let withData = buckets.filter { $0.value > 0 }.count
        let elapsed = buckets.filter { !$0.isFuture }.count
        return averageValue > 0 && withData > 1 && Double(withData) >= Double(elapsed) * 0.25
    }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { proxy in
                let height = proxy.size.height

                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(buckets) { bucket in
                        bar(bucket, height: height)
                    }
                }
                .overlay {
                    if showsAverage {
                        averageOverlay(height: height)
                    }
                }
            }

            HStack(spacing: spacing) {
                ForEach(buckets) { bucket in
                    Text(bucket.label)
                        .font(.app(.caption2, weight: .medium))
                        .foregroundStyle(bucket.isCurrent ? Color.PrimaryText : Color.SubtitleText)
                        .fixedSize()
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func bar(_ bucket: ChartBucket, height: CGFloat) -> some View {
        let valueHeight = bucket.value > 0 ? max(3, height * bucket.value / maxValue) : 0
        let dimmed = emphasisesCurrent && !bucket.isCurrent

        return ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color.PrimaryText.opacity(bucket.isFuture ? trackOpacity / 2 : trackOpacity))

            if valueHeight > 0 {
                RoundedRectangle(cornerRadius: min(radius, valueHeight / 2), style: .continuous)
                    .fill(Color.PrimaryText.opacity(dimmed ? 0.7 : 1))
                    .frame(height: valueHeight)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// The label sits just above the line, or just below it when the line is too close to the top.
    private func averageOverlay(height: CGFloat) -> some View {
        let averageY = height - height * averageValue / maxValue
        let above = averageY - 2 - averageLabelHeight
        let labelY = above >= 0 ? above : min(averageY + 2, height - averageLabelHeight)

        return ZStack(alignment: .topTrailing) {
            HorizontalLine()
                .stroke(Color.SubtitleText, style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [3, 3]))
                .frame(height: 1)
                .offset(y: averageY)

            Text("TB \(Text(average.compact).fontWeight(.semibold))")
                .font(.app(.caption2, weight: .medium))
                .foregroundStyle(Color.SubtitleText)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 5)
                .frame(height: averageLabelHeight)
                .background(Color.PrimaryBackground.opacity(0.9), in: Capsule())
                .offset(y: labelY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }
}

private struct HorizontalLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

/// The share bar and top categories from the Insights tab's Categories card.
private struct CategoryShares: View {
    let shares: [SpendingSummary.Share]

    private var top: [SpendingSummary.Share] {
        Array(shares.prefix(3))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if shares.isEmpty {
                Text("Chưa có khoản chi")
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(Color.SubtitleText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                shareBar

                VStack(alignment: .leading, spacing: 5) {
                    ForEach(top.indices, id: \.self) { index in
                        let share = top[index]
                        HStack(spacing: 6) {
                            CategoryTile(iconKey: share.iconKey, colorKey: share.colorKey, size: 20)

                            Text(share.name)
                                .font(.app(.footnote, weight: .medium))
                                .foregroundStyle(Color.PrimaryText)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Text("\(Int((share.share * 100).rounded()))%")
                                .font(.app(.footnote, weight: .medium))
                                .foregroundStyle(Color.SubtitleText)
                                .lineLimit(1)
                                .layoutPriority(1)
                        }
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }

            QuickActions()
        }
    }

    private var shareBar: some View {
        let shown = shares.filter { $0.share >= 0.01 }
        let shownTotal = shown.reduce(0) { $0 + $1.share }

        return GeometryReader { proxy in
            let available = proxy.size.width - 2 * CGFloat(max(0, shown.count - 1))

            HStack(spacing: 2) {
                ForEach(shown.indices, id: \.self) { index in
                    Rectangle()
                        .fill(Color(shown[index].colorKey))
                        .frame(width: max(4, available * shown[index].share / max(shownTotal, 0.0001)))
                }
            }
        }
        .frame(height: 10)
        .clipShape(Capsule())
        .accessibilityHidden(true)
    }
}

/// A category's SF Symbol on its tinted square, in place of Dime's emoji tile.
private struct CategoryTile: View {
    let iconKey: String
    let colorKey: String
    let size: CGFloat

    var body: some View {
        Image(systemName: iconKey)
            .font(.app(size: size * 0.42, weight: .bold))
            .foregroundStyle(Color(colorKey))
            .frame(width: size, height: size)
            .background(Color(colorKey).opacity(0.25), in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// W02 and W05 in the app, as icons only: a label does not fit beside the categories.
private struct QuickActions: View {
    var body: some View {
        HStack(spacing: 8) {
            action("qrcode.viewfinder", label: "Quét QR", url: "chi://scan")
            action("plus", label: "Thêm khoản chi", url: "chi://new-expense")
        }
    }

    private func action(_ symbol: String, label: String, url: String) -> some View {
        Link(destination: URL(string: url)!) {
            Image(systemName: symbol)
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(Color.LightIcon)
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(Color.DarkBackground, in: Capsule())
        }
        .accessibilityLabel(label)
    }
}
