import SwiftUI

/// W09-07 Bảo mật — docs/sd/02-screens.md.
struct SecuritySettingsScreen: View {
    @Environment(AppData.self) private var store
    @Environment(AppLock.self) private var lock
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            Section {
                // Turning it on asks for Face ID once; without a passcode it stays off (MSG-E14).
                Toggle("Khóa bằng \(lock.methodName)", isOn: Binding(
                    get: { store.appLockEnabled },
                    set: { isOn in
                        Task {
                            if let message = await lock.setEnabled(isOn) { router.show(message) }
                        }
                    }
                ))
                .font(.app(.body))
                .tint(Color.lime)
                .disabled(lock.isAuthenticating)
            } footer: {
                Text("Khi bật, chi. yêu cầu \(lock.methodName) mỗi khi mở ứng dụng hoặc quay lại sau 60 giây, và che nội dung khi chuyển ứng dụng. Nếu xác thực thất bại, bạn có thể dùng mật mã thiết bị.")
            }
            .listRowBackground(Color.SecondaryBackground)
        }
        .chiListStyle()
        .navigationTitle("Bảo mật")
        .navigationBarTitleDisplayMode(.inline)
    }
}
