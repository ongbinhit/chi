import SwiftUI

// Moved out of ViewExtension.swift unchanged, so the share extension can build the confirmation sheet without the
// app-only parts of that file (docs/pd/04-platform.md, 4.9).

extension View {
    @ViewBuilder func glassBackground<S: Shape>(in shape: S, tint: Color? = nil, interactive: Bool = true, fallback: Color = Color.SecondaryBackground) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(interactive ? Glass.regular.tint(tint).interactive() : Glass.regular.tint(tint), in: shape)
        } else {
            background(fallback, in: shape)
        }
    }

    @ViewBuilder func sheetBackground() -> some View {
        if #available(iOS 26.0, *) {
            self
        } else {
            background(Color.PrimaryBackground)
        }
    }
}

extension Color {
    static let glassTint = Color.PrimaryText.opacity(0.1)
}
