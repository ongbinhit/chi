@testable import ChiData
import ChiDomain
import Foundation
import Testing

@MainActor
struct StoreLocationTests {
    private func defaults() -> UserDefaults {
        UserDefaults(suiteName: "chi.tests.\(UUID().uuidString)") ?? .standard
    }

    @Test("PD-3-11: chuyển store sang App Group giữ nguyên dữ liệu, thay bản cũ ở đích và xóa bản ở app")
    func move() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "chi-store-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let old = folder.appending(path: "app/default.store")
        let new = folder.appending(path: "group/Library/Application Support/default.store")
        try FileManager.default.createDirectory(at: old.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: new.deletingLastPathComponent(), withIntermediateDirectories: true)
        let appDefaults = defaults()
        let now = date(2026, 11, 28, 10)

        do {
            let stack = try DataStack(url: old, defaults: appDefaults, now: { now })
            let food = try #require(stack.category(named: "Ăn uống"))
            _ = try stack.transactions.addManual(ManualDraft(amount: Money(455_000), occurredAt: date(2026, 11, 27), categoryID: food.id, note: nil))
        }
        // An older copy already at the target, like the one SwiftData made on its own.
        do {
            _ = try DataStack(url: new, defaults: defaults(), now: { now })
        }

        try StoreLocation.move(from: old, to: new)

        #expect(!FileManager.default.fileExists(atPath: old.path))
        let moved = try DataStack(url: new, defaults: appDefaults, now: { now })
        #expect(moved.transactions.items(in: nil).map(\.amount) == [Money(455_000)])
        #expect(moved.categories.all().count == 15)
    }

    @Test("PD-3-11: dữ liệu còn nằm trong WAL (chưa checkpoint) cũng được chuyển")
    func moveKeepsWriteAheadLog() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "chi-store-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let live = folder.appending(path: "live/default.store")
        let left = folder.appending(path: "app/default.store")
        let new = folder.appending(path: "group/default.store")
        for url in [live, left] {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        }
        let now = date(2026, 11, 28, 10)
        let stack = try DataStack(url: live, defaults: defaults(), now: { now })
        let food = try #require(stack.category(named: "Ăn uống"))
        for day in 1 ... 20 {
            _ = try stack.transactions.addManual(ManualDraft(amount: Money(Int64(day) * 1_000), occurredAt: date(2026, 11, day), categoryID: food.id, note: nil))
        }
        // The files as a process leaves them while the store is open: recent pages only in the WAL.
        let wal = try FileManager.default.attributesOfItem(atPath: live.path + "-wal")[.size] as? Int ?? 0
        #expect(wal > 0)
        for suffix in ["", "-shm", "-wal"] {
            try FileManager.default.copyItem(atPath: live.path + suffix, toPath: left.path + suffix)
        }

        try StoreLocation.move(from: left, to: new)

        let moved = try DataStack(url: new, defaults: defaults(), now: { now })
        #expect(moved.transactions.items(in: nil).count == 20)
        _ = stack
    }
}
