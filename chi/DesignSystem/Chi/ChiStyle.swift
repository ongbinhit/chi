import SwiftUI

// chi. additions to Dime's design system (docs/sd/02-screens.md, 2.3).
// Plain values only: nothing here knows chi.'s domain types (docs/sd/07-architecture.md, KT-07).

extension Color {
    /// chi.'s accent: the scan button, primary actions, budget progress.
    static let lime = Color(hex: "#A3E635")
    /// Text and icons on lime, about 12:1 contrast. Never put lime text on a light background.
    static let onLime = Color(hex: "#161616")
    /// Lime for icons on the screen or card background: a deep lime (#4D7C0F) in light mode, plain lime in dark.
    static let limeIcon = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(Color.lime) : UIColor(Color(hex: "#4D7C0F"))
    })
    static let warning = Color.orange
}

struct ChiPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(.body, weight: .semibold))
            .foregroundStyle(Color.onLime)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Color.lime, in: Capsule())
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct ChiSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(.body, weight: .semibold))
            .foregroundStyle(Color.PrimaryText)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.SecondaryBackground, in: Capsule())
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == ChiPrimaryButtonStyle {
    static var chiPrimary: ChiPrimaryButtonStyle { ChiPrimaryButtonStyle() }
}

extension ButtonStyle where Self == ChiSecondaryButtonStyle {
    static var chiSecondary: ChiSecondaryButtonStyle { ChiSecondaryButtonStyle() }
}

/// A rounded panel on the secondary background, the building block of card screens.
struct Card<Content: View>: View {
    private let spacing: CGFloat
    private let content: Content

    init(spacing: CGFloat = 12, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.SecondaryBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// A label and a value on one line, used for detail cards.
struct InfoRow<Accessory: View>: View {
    let label: String
    let value: String
    private let accessory: Accessory

    init(_ label: String, value: String, @ViewBuilder accessory: () -> Accessory) {
        self.label = label
        self.value = value
        self.accessory = accessory()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .font(.app(.subheadline))
                .foregroundStyle(Color.SubtitleText)
            Spacer(minLength: 12)
            Text(value)
                .font(.app(.body, weight: .medium))
                .foregroundStyle(Color.PrimaryText)
                .multilineTextAlignment(.trailing)
            accessory
        }
    }
}

extension InfoRow where Accessory == EmptyView {
    init(_ label: String, value: String) {
        self.init(label, value: value) { EmptyView() }
    }
}

struct Badge: View {
    let text: String
    var tint: Color = .SubtitleText

    var body: some View {
        Text(text)
            .font(.app(.caption, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tint.opacity(0.15), in: Capsule())
    }
}

struct ProgressBar: View {
    /// 0 to 1. Values outside are clamped.
    let fraction: Double
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(tint.opacity(0.2))
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 10)
        .accessibilityValue(Text("\(Int(fraction * 100)) phần trăm"))
    }
}

struct SectionTitle: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack {
            Text(title)
                .font(.app(.title3, weight: .semibold))
                .foregroundStyle(Color.PrimaryText)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(Color.SubtitleText)
            }
        }
    }
}

/// The "chi." logo from docs/logo (Assets.xcassets/ChiLogo): dark letters in light mode, white in dark, lime full stop.
struct ChiWordmark: View {
    /// Height of the logo.
    var size: CGFloat = 48

    var body: some View {
        Image("ChiLogo")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(height: size)
            .accessibilityLabel("chi.")
    }
}

extension View {
    /// Screen background used everywhere, as in Dime.
    func screenBackground() -> some View {
        background(Color.PrimaryBackground.ignoresSafeArea())
    }

    /// Lists styled like Dime: no grouped grey, the app background behind.
    func chiListStyle() -> some View {
        listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .screenBackground()
    }
}
