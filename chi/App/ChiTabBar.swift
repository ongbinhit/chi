import SwiftUI

/// Dime's tab bar layout with chi.'s tabs and the lime scan button in the middle (docs/sd/02-screens.md, 2.3).
struct ChiTabBar: View {
    let selectedTab: AppTab
    let onSelect: (AppTab) -> Void
    let onScan: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            tabButton(.overview)
            tabButton(.transactions)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onScan()
            } label: {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color.onLime)
                    .frame(width: 68, height: 44)
                    .background(Color.lime, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(BouncyButton(duration: 0.15, scale: 0.92))
            .padding(.horizontal, 8)
            .accessibilityLabel("Quét QR")

            tabButton(.insights)
            tabButton(.settings)
        }
        .padding(.horizontal, 15)
        .padding(.top, 10)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(stops: [
                .init(color: Color.PrimaryBackground.opacity(0), location: 0),
                .init(color: Color.PrimaryBackground.opacity(0.9), location: 0.4),
                .init(color: Color.PrimaryBackground, location: 1)
            ], startPoint: .top, endPoint: .bottom)
                .padding(.top, -24)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
        }
    }

    private func tabButton(_ tab: AppTab) -> some View {
        Button {
            onSelect(tab)
        } label: {
            Image(tab.iconAsset)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: 26, maxHeight: 26)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selectedTab == tab ? Color.DarkIcon : Color.GreyIcon)
                .contentShape(Rectangle())
        }
        .buttonStyle(StaticButtonStyle())
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selectedTab == tab ? [.isButton, .isSelected] : .isButton)
    }
}

extension View {
    /// Room at the bottom of tab root screens so content can scroll clear of the tab bar.
    func tabBarSpace() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: 64)
        }
    }
}
