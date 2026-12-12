import ChiDomain
import CoreData
import Foundation

/// Where the SwiftData store lives (docs/pd/03-data.md, PD-3-11): in the App Group, so the share extension can record
/// an expense from a receipt. Stores from before the share extension sit in the app's own container; the app moves
/// them over once with Core Data's store copy, which takes the write-ahead log along.
public enum StoreLocation {
    static let fileName = "default.store"

    /// In the App Group container; nil without the App Group entitlement.
    public static var shared: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SpendingSnapshot.appGroupID)?
            .appending(path: "Library/Application Support/\(fileName)")
    }

    /// For the share extension: the shared store once the app has made or moved it, so the extension never opens an
    /// empty or old one.
    public static var sharedIfReady: URL? {
        shared.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil }
    }

    /// For the app, before it opens its store: moves a store left in the app's container to the App Group and returns
    /// the place to open. When moving fails the old place is returned, so nothing is lost (the extension then waits).
    public static func prepareForApp() -> URL? {
        guard let shared else { return nil }
        let old = URL.applicationSupportDirectory.appending(path: fileName)
        guard FileManager.default.fileExists(atPath: old.path) else { return shared }
        do {
            try move(from: old, to: shared)
            return shared
        } catch {
            DataLog.logger.error("Moving the store to the App Group failed: \(String(describing: error), privacy: .public)")
            return old
        }
    }

    /// Replaces whatever is at `target` with the store at `source`, then removes `source`.
    static func move(from source: URL, to target: URL) throws {
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: NSManagedObjectModel())
        try coordinator.replacePersistentStore(at: target, withPersistentStoreFrom: source, type: .sqlite)
        try coordinator.destroyPersistentStore(at: source, type: .sqlite)
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(atPath: source.path + suffix)
        }
    }
}

public extension DataStack {
    /// What the home screen widget shows (docs/pd/04-platform.md, 4.8), written by the app and the share extension.
    func writeSpendingSnapshot(now: Date = .now) throws {
        guard let url = SpendingSnapshot.fileURL else { return }
        let calendar = Calendar.chi
        let since = calendar.date(byAdding: .day, value: -SpendingSnapshot.historyDays, to: calendar.startOfDay(for: now)) ?? now
        let snapshot = SpendingSnapshot.make(transactions.items(in: DateInterval(start: since, end: now)), categories: categories.all(), now: now)
        try JSONEncoder().encode(snapshot).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
