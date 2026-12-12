import SwiftUI

/// C03 Màn hình khóa — docs/sd/02-screens.md. Shows nothing about spending.
struct LockScreen: View {
    @Environment(AppLock.self) private var lock
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            ChiWordmark(size: 64)
            Text("Scan. Pay. Track.")
                .font(.app(.headline))
                .foregroundStyle(Color.SubtitleText)
            Spacer()
            Button {
                Task { await unlock() }
            } label: {
                Label("Mở khóa", systemImage: "faceid")
            }
            .buttonStyle(.chiPrimary)
            .disabled(lock.isAuthenticating)
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .screenBackground()
        .task {
            // BR-LOCK-03: ask as soon as the lock shows.
            await unlock()
        }
    }

    private func unlock() async {
        if let message = await lock.unlock() {
            router.show(message)
        }
    }
}

/// BR-LOCK-02: covers the app while it is inactive, so the app switcher shows no spending.
struct PrivacyCover: View {
    var body: some View {
        ChiWordmark(size: 64)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .screenBackground()
            .ignoresSafeArea()
    }
}
