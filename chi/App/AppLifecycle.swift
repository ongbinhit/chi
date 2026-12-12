import os
import SwiftUI

/// What runs when the app starts or comes back (docs/pd/04-platform.md, 4.6), in a fixed order: recurring expenses
/// first since they need no screen, then the lock.
@MainActor
final class AppLifecycle {
    private let data: AppData
    private let lock: AppLock
    private let widgetSnapshot: WidgetSnapshotWriter
    private var hasLaunched = false
    private var backgroundedAt: Date?

    init(data: AppData, lock: AppLock) {
        self.data = data
        self.lock = lock
        widgetSnapshot = WidgetSnapshotWriter(stack: data.stack)
    }

    func handle(_ phase: ScenePhase) {
        switch phase {
        case .active:
            generateDueRecurring()
            if !hasLaunched {
                hasLaunched = true
                lock.lockIfNeeded(afterBackground: nil)
            } else if let backgroundedAt {
                lock.lockIfNeeded(afterBackground: Date().timeIntervalSince(backgroundedAt))
                // An expense may have come in from the share extension meanwhile.
                data.stack.changes.storeMayHaveChanged()
            }
            backgroundedAt = nil
        case .inactive:
            // Still in the foreground here, so the widget reload is not counted against its budget.
            widgetSnapshot.writeIfChanged()
        case .background:
            backgroundedAt = Date()
            widgetSnapshot.writeIfChanged()
        default:
            break
        }
    }

    /// BR-REC-01. A failure only logs; it must not stop the app from opening.
    private func generateDueRecurring() {
        do {
            try data.stack.recurring.generateDue()
        } catch {
            Logger(subsystem: "download.homelabx.chi", category: "lifecycle").error("Recurring generation failed")
        }
    }
}
