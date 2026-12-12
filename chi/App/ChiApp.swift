import ChiData
import os
import SwiftUI
import UIKit

@main
struct ChiApp: App {
    @State private var data: AppData
    @State private var router = AppRouter()
    @State private var lock: AppLock
    private let lifecycle: AppLifecycle

    init() {
        NavigationBarStyle.apply()
        let stack = Self.makeStack()
        let data = AppData(stack: stack)
        let lock = AppLock(settings: stack.settings)
        _data = State(initialValue: data)
        _lock = State(initialValue: lock)
        lifecycle = AppLifecycle(data: data, lock: lock)
    }

    var body: some Scene {
        WindowGroup {
            RootView(lifecycle: lifecycle)
                .environment(data)
                .environment(router)
                .environment(lock)
        }
    }

    /// docs/pd/01-structure.md, 1.5. Without its store the app cannot work, so a failure here stops it after logging.
    @MainActor
    private static func makeStack() -> DataStack {
        do {
            return try DataStack(url: StoreLocation.prepareForApp())
        } catch {
            Logger(subsystem: "download.homelabx.chi", category: "data").fault("Cannot open the store: \(String(describing: error), privacy: .public)")
            fatalError("Cannot open the data store")
        }
    }
}

/// Navigation titles in SF Pro Rounded, matching Dime's default app font.
private enum NavigationBarStyle {
    static func apply() {
        let appearance = UINavigationBar.appearance()
        appearance.largeTitleTextAttributes = [.font: rounded(size: 34, weight: .bold)]
        appearance.titleTextAttributes = [.font: rounded(size: 17, weight: .semibold)]
    }

    private static func rounded(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let font = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = font.fontDescriptor.withDesign(.rounded) else { return font }
        return UIFont(descriptor: descriptor, size: size)
    }
}
