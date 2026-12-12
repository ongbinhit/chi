import ChiDomain
import SwiftUI

/// The tab bar, each tab's navigation stack, and what shows over everything: W02, toasts, C03.
struct RootView: View {
    let lifecycle: AppLifecycle

    @Environment(AppRouter.self) private var router
    @Environment(AppLock.self) private var lock
    @Environment(AppData.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack(alignment: .bottom) {
            ForEach(AppTab.allCases) { tab in
                NavigationStack(path: pathBinding(tab)) {
                    rootScreen(tab)
                        .appDestinations()
                }
                .opacity(router.selectedTab == tab ? 1 : 0)
                .allowsHitTesting(router.selectedTab == tab)
                .accessibilityHidden(router.selectedTab != tab)
            }

            if router.paths[router.selectedTab, default: []].isEmpty {
                ChiTabBar(selectedTab: router.selectedTab, onSelect: router.select) {
                    router.isScanning = true
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: router.paths[router.selectedTab, default: []].isEmpty)
        .fullScreenCover(isPresented: unlocked(\.isScanning)) {
            PaymentFlowView()
        }
        .sheet(isPresented: unlocked(\.isAddingExpense)) {
            TransactionFormScreen(mode: .add)
        }
        .onOpenURL(perform: router.open)
        .toast(isPresenting: toastBinding, duration: 2.5) {
            let message = router.toast
            return AlertToast(
                displayMode: .hud,
                type: message?.isError == true ? .error(Color.AlertRed) : .complete(Color.IncomeGreen),
                title: message?.text
            )
        }
        .overlay {
            if lock.isLocked {
                LockScreen()
                    .transition(.opacity)
            } else if store.appLockEnabled, scenePhase != .active {
                // BR-LOCK-02: nothing to see in the app switcher.
                PrivacyCover()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: lock.isLocked)
        .preferredColorScheme(store.appearance.colorScheme)
        .onChange(of: scenePhase) { _, phase in
            lifecycle.handle(phase)
        }
        .task {
            lifecycle.handle(scenePhase)
        }
    }

    @ViewBuilder private func rootScreen(_ tab: AppTab) -> some View {
        switch tab {
        case .overview: HomeScreen()
        case .transactions: TransactionListScreen()
        case .insights: InsightsScreen()
        case .settings: SettingsScreen()
        }
    }

    private func pathBinding(_ tab: AppTab) -> Binding<[AppRoute]> {
        Binding(
            get: { router.paths[tab, default: []] },
            set: { router.paths[tab] = $0 }
        )
    }

    /// Waits for C03, so a widget link never opens W02 or W05 over the lock.
    private func unlocked(_ flag: ReferenceWritableKeyPath<AppRouter, Bool>) -> Binding<Bool> {
        Binding(
            get: { router[keyPath: flag] && !lock.isLocked },
            set: { router[keyPath: flag] = $0 }
        )
    }

    private var toastBinding: Binding<Bool> {
        Binding(
            get: { router.toast != nil },
            set: { if !$0 { router.toast = nil } }
        )
    }
}

extension View {
    func appDestinations() -> some View {
        navigationDestination(for: AppRoute.self) { route in
            AppRouteDestination(route: route)
        }
    }
}

private struct AppRouteDestination: View {
    let route: AppRoute

    var body: some View {
        switch route {
        case let .transactions(filter): TransactionListScreen(filter: filter, isPushed: true)
        case let .transactionDetail(id): TransactionDetailScreen(transactionID: id)
        case let .categoryInsights(categoryID, period): CategoryInsightsScreen(categoryID: categoryID, period: period)
        case .bankApp: BankAppScreen()
        case .monthlyBudget: MonthlyBudgetScreen()
        case .categories: CategoryListScreen()
        case .recurring: RecurringListScreen()
        case .security: SecuritySettingsScreen()
        case .backup: BackupScreen()
        case .export: ExportScreen()
        case .appearance: AppearanceScreen()
        case .about: AboutScreen()
        }
    }
}

extension Appearance {
    var colorScheme: ColorScheme? {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: nil
        }
    }
}
