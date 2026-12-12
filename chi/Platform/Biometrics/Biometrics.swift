import LocalAuthentication

/// How the device can confirm its owner (docs/pd/04-platform.md, 4.5).
enum BiometricAvailability: Equatable {
    case faceID
    case touchID
    case passcodeOnly
    /// No passcode set: nothing can lock the app (BR-LOCK-04).
    case none
}

protocol Biometric {
    func availability() -> BiometricAvailability
    /// Face ID or Touch ID, with the device passcode when that fails (BR-LOCK-03).
    func authenticate(reason: String) async -> Bool
}

struct DeviceBiometrics: Biometric {
    func availability() -> BiometricAvailability {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else { return .none }
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return .passcodeOnly }
        switch context.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        default: return .passcodeOnly
        }
    }

    func authenticate(reason: String) async -> Bool {
        do {
            return try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch {
            return false
        }
    }
}
