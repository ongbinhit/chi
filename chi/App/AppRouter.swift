import ChiDomain
import Foundation
import Observation

enum AppTab: String, CaseIterable, Identifiable {
    case overview
    case transactions
    case insights
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Tổng quan"
        case .transactions: "Giao dịch"
        case .insights: "Thống kê"
        case .settings: "Cài đặt"
        }
    }

    /// Dime's tab bar icons in Assets.xcassets/TabBarIcons.
    var iconAsset: String {
        switch self {
        case .overview: "Budget"
        case .transactions: "Log"
        case .insights: "Insights"
        case .settings: "Settings"
        }
    }
}

/// Screens pushed onto a tab's stack. One enum for every tab because W07 and W09-02 open from more than one tab.
enum AppRoute: Hashable {
    case transactions(TransactionFilter) // W06 opened from W01, W08 or W08-01, with a back button
    case transactionDetail(UUID) // W07
    case categoryInsights(categoryID: UUID, period: StatsPeriod) // W08-01
    case bankApp // W09-01 Ngân hàng
    case monthlyBudget // W09-02
    case categories // W09-03
    case recurring // W09-05
    case security // W09-07
    case backup // W09-08
    case export // W09-09
    case appearance // W09-10
    case about // W09-11
}

/// App-wide navigation state (docs/sd/07-architecture.md, 7.7).
@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .overview
    var paths: [AppTab: [AppRoute]] = [:]
    /// W02 and W03, full screen.
    var isScanning = false
    /// W05 opened from the widget's "Thêm khoản chi".
    var isAddingExpense = false
    var toast: AppMessage?

    /// Links from the home screen widget: `chi://insights`, `chi://scan` and `chi://new-expense`.
    func open(_ url: URL) {
        guard url.scheme == "chi" else { return }
        switch url.host() {
        case "insights":
            isScanning = false
            selectedTab = .insights
        case "scan":
            isAddingExpense = false
            isScanning = true
        case "new-expense":
            isScanning = false
            isAddingExpense = true
        default:
            break
        }
    }

    func select(_ tab: AppTab) {
        if tab == selectedTab {
            paths[tab] = []
        }
        selectedTab = tab
    }

    func push(_ route: AppRoute) {
        paths[selectedTab, default: []].append(route)
    }

    func show(_ message: AppMessage) {
        toast = message
    }
}
