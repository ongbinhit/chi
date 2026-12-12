import ChiDomain
import Foundation
import Observation

/// Settings of docs/sd/03-data.md, 3.3, kept in UserDefaults (docs/pd/03-data.md, 3.9). Each change is written
/// straight away.
@MainActor
@Observable
public final class SettingsStore {
    private enum Key {
        static let defaultBankBin = "chi.defaultBankBin"
        static let monthlyBudget = "chi.monthlyBudget"
        static let appLockEnabled = "chi.appLockEnabled"
        static let appearance = "chi.appearance"
        static let categorySortMode = "chi.categorySortMode"
        static let defaultCategoriesSeeded = "chi.defaultCategoriesSeeded"
    }

    public static let vietcombankBin = "970436"

    @ObservationIgnored private let defaults: UserDefaults

    /// W09-01: the bank app "Tiếp tục" opens first.
    public var defaultBankBin: String {
        didSet { defaults.set(defaultBankBin, forKey: Key.defaultBankBin) }
    }

    /// Nil until a budget is set (BR-BUD-01).
    public var monthlyBudget: Money? {
        didSet {
            if let monthlyBudget { defaults.set(monthlyBudget.dong, forKey: Key.monthlyBudget) } else { defaults.removeObject(forKey: Key.monthlyBudget) }
        }
    }

    public var appLockEnabled: Bool {
        didSet { defaults.set(appLockEnabled, forKey: Key.appLockEnabled) }
    }

    public var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) }
    }

    /// BR-DM-12.
    public var categorySortMode: CategorySortMode {
        didSet { defaults.set(categorySortMode.rawValue, forKey: Key.categorySortMode) }
    }

    public var defaultCategoriesSeeded: Bool {
        didSet { defaults.set(defaultCategoriesSeeded, forKey: Key.defaultCategoriesSeeded) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaultBankBin = defaults.string(forKey: Key.defaultBankBin) ?? Self.vietcombankBin
        monthlyBudget = (defaults.object(forKey: Key.monthlyBudget) as? NSNumber).map { Money($0.int64Value) }
        appLockEnabled = defaults.bool(forKey: Key.appLockEnabled)
        appearance = defaults.string(forKey: Key.appearance).flatMap(Appearance.init(rawValue:)) ?? .system
        categorySortMode = defaults.string(forKey: Key.categorySortMode).flatMap(CategorySortMode.init(rawValue:)) ?? .manual
        defaultCategoriesSeeded = defaults.bool(forKey: Key.defaultCategoriesSeeded)
    }

    /// What a backup carries (BR-BAK-02): everything but app lock.
    public var backupSettings: BackupSettings {
        BackupSettings(defaultBankBin: defaultBankBin, monthlyBudget: monthlyBudget, appearance: appearance, categorySortMode: categorySortMode)
    }

    func apply(_ settings: BackupSettings) {
        defaultBankBin = settings.defaultBankBin
        monthlyBudget = settings.monthlyBudget
        appearance = settings.appearance
        categorySortMode = settings.categorySortMode
    }
}
