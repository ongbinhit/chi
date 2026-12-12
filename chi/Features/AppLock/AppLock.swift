import ChiData
import Foundation
import Observation

/// App lock (docs/sd/04-business-logic.md, 4.12; docs/pd/05-features.md, 5.9): whether C03 covers the app.
@MainActor
@Observable
final class AppLock {
    /// BR-LOCK-01 [Đề xuất: 60 giây].
    static let relockAfter: TimeInterval = 60

    private(set) var isLocked = false
    private(set) var isAuthenticating = false
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let biometrics: any Biometric

    init(settings: SettingsStore, biometrics: any Biometric = DeviceBiometrics()) {
        self.settings = settings
        self.biometrics = biometrics
    }

    var isEnabled: Bool { settings.appLockEnabled }

    /// "Face ID", "Touch ID" or "mật mã" for labels.
    var methodName: String {
        switch biometrics.availability() {
        case .faceID: "Face ID"
        case .touchID: "Touch ID"
        case .passcodeOnly, .none: "mật mã"
        }
    }

    /// BR-LOCK-01: at launch (`nil`), or after at least 60 seconds in the background.
    func lockIfNeeded(afterBackground elapsed: TimeInterval?) {
        guard settings.appLockEnabled else { return }
        if let elapsed, elapsed < Self.relockAfter { return }
        isLocked = true
    }

    /// C03. Returns MSG-E14 when the device lost its passcode, which turns the lock off (BR-LOCK-04).
    func unlock() async -> AppMessage? {
        guard isLocked, !isAuthenticating else { return nil }
        guard biometrics.availability() != .none else {
            settings.appLockEnabled = false
            isLocked = false
            return .noPasscode
        }
        isAuthenticating = true
        defer { isAuthenticating = false }
        if await biometrics.authenticate(reason: "Mở khóa chi.") {
            isLocked = false
        }
        return nil
    }

    /// W09-07. Turning it on asks once, so the person knows it works; without a passcode it stays off (MSG-E14).
    func setEnabled(_ on: Bool) async -> AppMessage? {
        guard on else {
            settings.appLockEnabled = false
            return nil
        }
        guard biometrics.availability() != .none else { return .noPasscode }
        if await biometrics.authenticate(reason: "Bật khóa chi. bằng \(methodName)") {
            settings.appLockEnabled = true
        }
        return nil
    }
}
