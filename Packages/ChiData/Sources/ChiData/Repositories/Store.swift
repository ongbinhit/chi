import ChiDomain
import Foundation
import Observation
import os
import SwiftData

/// A write the repositories refuse or could not finish (docs/pd/03-data.md, 3.4).
public enum RepositoryError: Error, Equatable, Sendable {
    /// The record is gone, e.g. deleted on another screen.
    case notFound
    /// DI-01 → MSG-E09.
    case invalidAmount
    /// BR-TXN-02 → MSG-E15.
    case futureDate
    /// BR-DM rules → MSG-E11, E16, E17.
    case category(CategoryRuleError)
    /// A required text field is empty or too long. The forms prevent it, so no message.
    case invalidText
    /// SwiftData failed to save → MSG-E18.
    case saveFailed
}

/// One counter for every write, so any screen that shows derived data recomputes after any change (BR-STAT-08,
/// PD-3-05). Category changes also move transactions, so a single counter is simpler than one per repository.
@MainActor
@Observable
public final class DataChanges {
    public private(set) var revision = 0

    public init() {}

    func bump() {
        revision += 1
    }

    /// The share extension may have written to the store while the app was away: everything showing data reads again.
    public func storeMayHaveChanged() {
        bump()
    }
}

enum DataLog {
    static let logger = Logger(subsystem: "download.homelabx.chi", category: "data")
}

/// The context and change counter every repository shares, plus the one way they write.
@MainActor
struct Store {
    let context: ModelContext
    let changes: DataChanges
    let now: @Sendable () -> Date

    func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) -> [T] {
        do {
            return try context.fetch(descriptor)
        } catch {
            DataLog.logger.error("Fetch failed: \(String(describing: error), privacy: .public)")
            return []
        }
    }

    func all<T: PersistentModel>(_ type: T.Type) -> [T] {
        fetch(FetchDescriptor<T>())
    }

    /// PD-3-04: check, change, save once. Any failure rolls every change back, so data is never half-written.
    func write<T>(_ body: () throws -> T) throws(RepositoryError) -> T {
        do {
            let result = try body()
            try context.save()
            changes.bump()
            return result
        } catch let error as RepositoryError {
            context.rollback()
            throw error
        } catch let error as CategoryRuleError {
            context.rollback()
            throw .category(error)
        } catch {
            context.rollback()
            DataLog.logger.error("Save failed: \(String(describing: error), privacy: .public)")
            throw .saveFailed
        }
    }
}

extension Money {
    /// DI-01, BR-PAY-01: above zero, at most 13 digits.
    var isValidAmount: Bool {
        dong > 0 && String(dong).count <= Money.maximumDigits
    }
}

extension String {
    /// Trimmed, with an empty result as nil.
    var trimmedOrNil: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
