import UIKit
import UniformTypeIdentifiers

/// Hands a transfer to a bank app with no screen in between (docs/pd/04-platform.md, 4.3): an image of the VietQR code
/// goes to the clipboard, then the app opens and the person pastes it there. Nothing is saved to Photos, and no text is
/// put on the clipboard (review 28/11/2026).
protocol BankHandoffing {
    @MainActor func open(_ apps: [PaymentApp], payload: String) async -> BankHandoff.Outcome
}

@MainActor
struct BankHandoff: BankHandoffing {
    enum Outcome: Equatable {
        /// `appID` is recorded as the transaction's bank app (BR-PAY-05).
        case opened(appID: String)
        case notInstalled(appName: String)
        case failed(appName: String)
    }

    /// How long the code stays on the clipboard (review 28/11/2026).
    static let clipboardLifetime: TimeInterval = 120

    /// Opens the first installed app in `apps`; the chosen one comes first (W09-01).
    func open(_ apps: [PaymentApp], payload: String) async -> Outcome {
        guard let app = apps.first(where: { BankLauncher.isInstalled($0) }) else {
            return .notInstalled(appName: apps.first?.name ?? "ứng dụng ngân hàng")
        }
        // The QR image only; kept on this device, never synced to the person's other devices, gone after 120 seconds.
        if let png = QRCodeImage.make(payload)?.pngData() {
            UIPasteboard.general.setItems(
                [[UTType.png.identifier: png]],
                options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(Self.clipboardLifetime)]
            )
        }
        return await BankLauncher.open(app) ? .opened(appID: app.id) : .failed(appName: app.name)
    }
}

extension BankHandoff.Outcome {
    /// MSG-E07, MSG-E08; nil when the bank app opened.
    var message: AppMessage? {
        switch self {
        case .opened: nil
        case let .notInstalled(name): .bankAppMissing(name)
        case let .failed(name): .bankAppFailed(name)
        }
    }
}
