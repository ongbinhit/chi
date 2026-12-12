import ChiDomain
import SwiftUI

/// W03's category choice: a few likely categories as tiles, and "Xem thêm" to open C01 for the rest and search.
/// The selected tile is lime. A category picked in C01 that is not among the tiles takes the first place.
struct CategoryQuickGrid: View {
    @Binding var selection: UUID?
    var payeeID: UUID?
    /// W03 passes `.payment`, so C01 shows its suggestion group; W05 uses `.general`.
    var pickerContext: CategoryPicker.Context = .general
    var isError = false

    @Environment(AppData.self) private var store
    @State private var isPicking = false

    private let count = 5
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(quickCategories) { category in
                tile(title: category.name, icon: category.iconKey, isSelected: selection == category.id) {
                    selection = category.id
                }
            }
            tile(title: "Xem thêm", icon: "ellipsis", isSelected: false) {
                isPicking = true
            }
        }
        .overlay {
            if isError {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.AlertRed, lineWidth: 1.5)
                    .padding(-4)
            }
        }
        .sheet(isPresented: $isPicking) {
            CategoryPicker(selection: $selection, context: pickerContext)
        }
    }

    /// The suggestions for this payee (C01's first group, Q14), topped up with top-level categories in order.
    private var quickCategories: [CategoryItem] {
        var items = store.suggestedCategories(payeeID: payeeID)
        for category in store.sortedCategories(parent: nil, hidden: false) where !items.contains(where: { $0.id == category.id }) {
            items.append(category)
        }
        if let selected = store.category(selection), !items.prefix(count).contains(where: { $0.id == selected.id }) {
            items.insert(selected, at: 0)
        }
        return Array(items.prefix(count))
    }

    private func tile(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                Text(title)
                    .font(.app(.subheadline, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(isSelected ? Color.onLime : Color.PrimaryText)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isSelected ? Color.lime : Color.SecondaryBackground, in: shape)
            .contentShape(shape)
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.96))
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
