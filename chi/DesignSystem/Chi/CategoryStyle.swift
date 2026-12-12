import SwiftUI

/// Category colours: asset names in Assets.xcassets/CategoryColors, each with a dark variant (docs/sd/03-data.md, 3.6).
enum CategoryPalette {
    static let keys: [String] = (1 ... 25).map(String.init)

    static func color(_ key: String) -> Color {
        Color(key)
    }
}

/// The icons a category can use: SF Symbols (docs/sd/03-data.md, 3.5 and 3.6).
enum CategoryIcons {
    static let all: [String] = [
        "fork.knife", "cup.and.saucer", "takeoutbag.and.cup.and.straw", "birthday.cake", "wineglass",
        "bag", "cart", "tshirt", "gift", "creditcard",
        "car", "car.side", "bicycle", "tram", "airplane",
        "fuelpump", "parkingsign", "wrench.and.screwdriver", "house", "bolt",
        "drop", "wifi", "phone", "cross.case", "pills",
        "heart", "dumbbell", "gamecontroller", "film", "music.note",
        "book", "graduationcap", "figure.2.and.child.holdinghands", "pawprint", "leaf",
        "desktopcomputer", "iphone", "cpu", "server.rack", "sparkles",
        "arrow.triangle.2.circlepath", "sunrise", "sun.max", "moon.stars", "ellipsis.circle"
    ]
}

/// A category's icon on its tinted rounded square.
struct CategoryIcon: View {
    let iconKey: String
    let colorKey: String
    var size: CGFloat = 40

    var body: some View {
        let tint = CategoryPalette.color(colorKey)
        Image(systemName: iconKey)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.18), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A selectable category tile, styled like Dime's CategoryTileGrid tiles.
struct CategoryTile: View {
    let name: String
    let iconKey: String
    let colorKey: String
    var isSelected: Bool = false
    var showsChildIndicator: Bool = false
    var isFavorite: Bool = false
    let action: () -> Void

    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        let tint = CategoryPalette.color(colorKey)
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: iconKey)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(tint)
                HStack(spacing: 2) {
                    Text(name)
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.PrimaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    if showsChildIndicator {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.SubtitleText)
                    }
                }
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 80)
            .background(shape.fill(tint.opacity(isSelected ? 0.4 : 0.18)))
            .overlay {
                if isSelected {
                    shape.strokeBorder(tint, lineWidth: 2)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isFavorite {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(Color.warning)
                        .padding(7)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.96))
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
