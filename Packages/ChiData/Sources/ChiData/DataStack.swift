import ChiDomain
import Foundation
import SwiftData

/// The storage of the app in one place: the SwiftData container, the repositories sharing its main context, and the
/// settings (docs/pd/01-structure.md, 1.5). Created once at launch, or in memory for tests and previews.
@MainActor
public final class DataStack {
    public let changes: DataChanges
    public let settings: SettingsStore
    public let transactions: TransactionRepository
    public let categories: CategoryRepository
    public let payees: PayeeRepository
    public let recurring: RecurringRepository
    public let backup: BackupService
    public let exporter: CSVExporter

    private let container: ModelContainer

    /// `url` comes from `StoreLocation`. Without one the store is in memory (tests) or in the app's own container;
    /// SwiftData is never left to choose, since it would pick the App Group on its own once the app has one.
    public init(inMemory: Bool = false, url: URL? = nil, defaults: UserDefaults = .standard, now: @escaping @Sendable () -> Date = { Date() }) throws {
        let schema = Schema(versionedSchema: ChiSchemaV1.self)
        let configuration = if let url {
            ModelConfiguration(schema: schema, url: url)
        } else {
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, groupContainer: .none)
        }
        container = try ModelContainer(for: schema, migrationPlan: ChiMigrationPlan.self, configurations: configuration)
        let context = container.mainContext
        context.autosaveEnabled = false

        changes = DataChanges()
        settings = SettingsStore(defaults: defaults)
        let store = Store(context: context, changes: changes, now: now)
        transactions = TransactionRepository(store: store)
        categories = CategoryRepository(store: store, settings: settings)
        payees = PayeeRepository(store: store)
        recurring = RecurringRepository(store: store)
        backup = BackupService(store: store, settings: settings)
        exporter = CSVExporter(store: store)

        Seeder.seedIfNeeded(store: store, settings: settings)
    }
}

/// SD 3.5: the default categories, once, at first launch (docs/pd/03-data.md, 3.9).
@MainActor
enum Seeder {
    static func seedIfNeeded(store: Store, settings: SettingsStore) {
        guard !settings.defaultCategoriesSeeded else { return }
        let hasCategories = ((try? store.context.fetchCount(FetchDescriptor<CategoryRecord>())) ?? 0) > 0
        do {
            if !hasCategories {
                try store.write {
                    DefaultCategories.seed(now: store.now()).forEach { store.context.insert(CategoryRecord($0)) }
                }
            }
            settings.defaultCategoriesSeeded = true
        } catch {
            // The flag stays off, so the next launch tries again.
            DataLog.logger.error("Seeding default categories failed")
        }
    }
}
