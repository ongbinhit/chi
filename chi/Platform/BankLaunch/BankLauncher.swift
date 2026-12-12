import UIKit

/// A bank or wallet app chi. can open (docs/sd/04-business-logic.md, 4.3; PoC P01).
struct PaymentApp: Identifiable, Hashable {
    /// The bank code in Resources/banks.json, which also names the logo.
    let id: String
    let name: String
    /// URL scheme; also listed under LSApplicationQueriesSchemes in Config/Info.plist.
    let scheme: String
    /// A verified link straight to the app's transfer screen (P05). Nil opens the home screen.
    var transferURL: URL? = nil

    var url: URL? { URL(string: "\(scheme)://") }
}

enum PaymentApps {
    /// Schemes confirmed on a device on 28/11/2026: both apps open (P01). Neither accepts a prefilled transfer from outside
    /// partners, so chi. puts the VietQR text on the clipboard. MoMo fills the transfer from "Dán" on its search bar.
    static let all: [PaymentApp] = [
        PaymentApp(id: "VCB", name: "Vietcombank", scheme: "vietcombankmobile"),
        // MoMo's "Chuyển tiền ngân hàng" screen (P05: read from the device log when Nếp opens MoMo, 28/11/2026).
        PaymentApp(id: "momo", name: "MoMo", scheme: "momo", transferURL: URL(string: "momo://?refId=sacombank_cashout"))
    ]

    /// The default bank's app first (W09-01), then the rest.
    static func ordered(defaultBankCode: String?) -> [PaymentApp] {
        all.filter { $0.id == defaultBankCode } + all.filter { $0.id != defaultBankCode }
    }
}

/// Opens bank apps. Only URL schemes are used; nothing about the payment leaves the phone through here.
@MainActor
enum BankLauncher {
    static func isInstalled(_ app: PaymentApp) -> Bool {
        guard let url = app.url else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// False when the app is missing or refused to open (MSG-E07, MSG-E08).
    static func open(_ app: PaymentApp) async -> Bool {
        guard let url = app.transferURL ?? app.url else { return false }
        return await UIApplication.shared.open(url)
    }
}

extension AppData {
    /// The bank apps in the order "Tiếp tục" and "Chuyển lại" try them (BR-PAY-02). Kept here, beside the app-only
    /// launcher, so AppData also builds in the share extension (docs/pd/04-platform.md, 4.9).
    var paymentApps: [PaymentApp] { PaymentApps.ordered(defaultBankCode: defaultBank?.code) }
}
