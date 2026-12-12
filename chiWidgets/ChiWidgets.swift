import ChiDomain
import SwiftUI
import WidgetKit

/// The home screen widgets of chi. (docs/pd/04-platform.md, 4.8).
@main
struct ChiWidgets: WidgetBundle {
    var body: some Widget {
        InsightsWidget()
    }
}

extension SpendingSnapshot {
    /// What the app wrote last; empty before the app has run once.
    static func stored() -> SpendingSnapshot {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url),
              let snapshot = try? JSONDecoder().decode(SpendingSnapshot.self, from: data)
        else { return SpendingSnapshot(generatedAt: .now, categories: [], days: []) }
        return snapshot
    }
}

extension Color {
    static let PrimaryText = Color("PrimaryText")
    static let SubtitleText = Color("SubtitleText")
    static let PrimaryBackground = Color("PrimaryBackground")
    static let DarkBackground = Color("DarkBackground")
    static let LightIcon = Color("LightIcon")
}

extension Font {
    /// SF Pro Rounded, as in the app (DesignSystem/Utilities/FontExtension.swift).
    static func app(_ style: Font.TextStyle, weight: Font.Weight) -> Font {
        .system(style, design: .rounded).weight(weight)
    }

    static func app(size: CGFloat, weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}
