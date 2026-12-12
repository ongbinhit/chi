import ChiData
import Foundation
import os
import WidgetKit

/// Hands the home screen widget its copy of the spending (docs/pd/04-platform.md, 4.8). Runs as the app stops being
/// active and only when the data changed since the last copy, so the widget's reload budget is not spent for nothing.
/// The copy holds amounts per day and category, never payees, account numbers or notes.
@MainActor
final class WidgetSnapshotWriter {
    private let stack: DataStack
    private var writtenRevision: Int?

    init(stack: DataStack) {
        self.stack = stack
    }

    func writeIfChanged() {
        let revision = stack.changes.revision
        guard revision != writtenRevision else { return }
        do {
            try stack.writeSpendingSnapshot()
            writtenRevision = revision
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            Logger(subsystem: "download.homelabx.chi", category: "widget").error("Widget snapshot not written")
        }
    }
}
