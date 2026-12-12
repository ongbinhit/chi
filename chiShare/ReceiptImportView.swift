import ChiData
import ChiDomain
import SwiftUI
import WidgetKit

/// W10 Ghi khoản chi từ ảnh (docs/sd/02-screens.md): reads the shared receipt, then the app's own W05 with what was
/// read filled in. Saving records a manual expense (BR-RCP-05) and refreshes the widget.
struct ReceiptImportView: View {
    let provider: NSItemProvider?
    let onClose: () -> Void

    private enum Phase {
        case reading
        /// The app has not made or moved the shared store yet (PD-3-11).
        case needsApp
        /// BR-RCP-04.
        case duplicate(TransactionItem)
        case form
    }

    @State private var phase = Phase.reading
    @State private var data: AppData?
    @State private var router = AppRouter()
    @State private var prefill: ManualPrefill?

    var body: some View {
        Group {
            switch phase {
            case .reading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Đang đọc ảnh…")
                        .font(.app(.subheadline, weight: .medium))
                        .foregroundStyle(Color.SubtitleText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .screenBackground()
            case .needsApp:
                notice(symbol: "app.badge", title: "Mở chi. một lần trước khi ghi khoản chi từ ảnh.", detail: nil) {
                    Button("Đóng", action: onClose).buttonStyle(.chiPrimary)
                }
            case let .duplicate(existing):
                notice(
                    symbol: "checkmark.circle.fill",
                    title: "Khoản chi này đã có trong chi.",
                    detail: "\(existing.amount.formatted) · \(DisplayFormat.dateTime(existing.occurredAt))"
                ) {
                    Button("Đóng", action: onClose).buttonStyle(.chiPrimary)
                    Button("Vẫn ghi") { phase = .form }.buttonStyle(.chiSecondary)
                }
            case .form:
                if let data {
                    TransactionFormScreen(mode: .add, onSaved: refreshWidget, prefill: prefill, close: onClose)
                        .environment(data)
                        .environment(router)
                }
            }
        }
        .toast(isPresenting: Binding(get: { router.toast?.isError == true }, set: { if !$0 { router.toast = nil } }), duration: 2.5) {
            AlertToast(displayMode: .hud, type: .error(Color.AlertRed), title: router.toast?.text)
        }
        .task { await load() }
    }

    private func notice(symbol: String, title: String, detail: String?, @ViewBuilder actions: () -> some View) -> some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Color.limeIcon)
            Text(title)
                .font(.app(.headline))
                .foregroundStyle(Color.PrimaryText)
                .multilineTextAlignment(.center)
            if let detail {
                Text(detail)
                    .font(.app(.subheadline))
                    .foregroundStyle(Color.SubtitleText)
            }
            VStack(spacing: 8, content: actions)
                .padding(.top, 8)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .screenBackground()
    }

    private func load() async {
        guard let url = StoreLocation.sharedIfReady, let stack = try? DataStack(url: url) else {
            phase = .needsApp
            return
        }
        // The app's settings (appearance, category order) live in its own defaults, not reachable here: the sheet
        // follows the system appearance and the default category order.
        data = AppData(stack: stack)
        let now = Date.now
        var reading = ReceiptReading()
        if let provider {
            reading = await ReceiptScanner.read(provider, now: now)
        }
        let date = reading.occurredAt ?? now
        prefill = ManualPrefill(amount: reading.amount, occurredAt: date, note: reading.note ?? "")
        if let amount = reading.amount {
            let window = ReceiptReader.duplicateWindow
            let nearby = stack.transactions.items(in: DateInterval(start: date.addingTimeInterval(-window), end: date.addingTimeInterval(window)))
            if let existing = ReceiptReader.duplicate(amount: amount, at: date, in: nearby) {
                phase = .duplicate(existing)
                return
            }
        }
        phase = .form
    }

    private func refreshWidget() {
        try? data?.stack.writeSpendingSnapshot()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
