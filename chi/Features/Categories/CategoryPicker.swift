import ChiDomain
import SwiftUI

/// C01 Chọn danh mục — docs/sd/02-screens.md. The public entry other features use to pick a category.
struct CategoryPicker: View {
    enum Context: Equatable {
        /// W05, W07, W09-06.
        case general
        /// W03: adds the suggestion group for this payee.
        case payment(payeeID: UUID?)
        /// W09-12, W09-13: choose where data moves to. No suggestions; `excluded` and their children are hidden.
        case target(excluded: Set<UUID>, topLevelOnly: Bool)
    }

    @Binding var selection: UUID?
    var context: Context = .general
    var title = "Chọn danh mục"

    @Environment(AppData.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var expandedParent: UUID?

    private let columns = 3

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if search.isEmpty {
                        if case let .payment(payeeID) = context {
                            suggestions(store.suggestedCategories(payeeID: payeeID))
                        }
                        allCategories
                    } else {
                        searchResults
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .screenBackground()
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Tìm danh mục")
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: Sections

    @ViewBuilder private func suggestions(_ categories: [CategoryItem]) -> some View {
        if !categories.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Đề xuất")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(Color.SubtitleText)
                tileRows(categories, expandable: false)
            }
        }
    }

    private var allCategories: some View {
        VStack(alignment: .leading, spacing: 10) {
            if case .payment = context {
                Text("Tất cả danh mục")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(Color.SubtitleText)
            }
            tileRows(topLevel, expandable: !isTopLevelOnly)
        }
    }

    private var searchResults: some View {
        let query = search.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "vi_VN"))
        let matches = selectable.filter {
            $0.name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "vi_VN")).contains(query)
        }
        return Group {
            if matches.isEmpty {
                Text("Không có danh mục phù hợp")
                    .font(.app(.body))
                    .foregroundStyle(Color.SubtitleText)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
            } else {
                tileRows(matches, expandable: false)
            }
        }
    }

    /// Tiles three to a row. Under the row holding the expanded parent, a strip of its subcategories.
    private func tileRows(_ categories: [CategoryItem], expandable: Bool) -> some View {
        let rows = stride(from: 0, to: categories.count, by: columns).map { Array(categories[$0 ..< min($0 + columns, categories.count)]) }
        return VStack(spacing: 10) {
            ForEach(rows, id: \.first?.id) { row in
                HStack(spacing: 10) {
                    ForEach(row) { category in
                        tile(category, expandable: expandable)
                    }
                    ForEach(0 ..< (columns - row.count), id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
                if expandable, let parentID = expandedParent, let parent = row.first(where: { $0.id == parentID }) {
                    childStrip(parent)
                }
            }
        }
    }

    private func tile(_ category: CategoryItem, expandable: Bool) -> some View {
        let hasChildren = expandable && !children(of: category.id).isEmpty
        return CategoryTile(
            name: category.name,
            iconKey: category.iconKey,
            colorKey: category.colorKey,
            isSelected: selection == category.id || (hasChildren && children(of: category.id).contains { $0.id == selection }),
            showsChildIndicator: hasChildren,
            isFavorite: category.isFavorite
        ) {
            if hasChildren {
                withAnimation(.snappy) {
                    expandedParent = expandedParent == category.id ? nil : category.id
                }
            } else {
                choose(category.id)
            }
        }
    }

    /// The parent itself first, as "{name} (chung)" (BR-TXN-09), then its subcategories.
    private func childStrip(_ parent: CategoryItem) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "\(parent.name) (chung)", category: parent)
                ForEach(children(of: parent.id)) { child in
                    chip(title: child.name, category: child)
                }
            }
            .padding(.vertical, 2)
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func chip(title: String, category: CategoryItem) -> some View {
        let tint = CategoryPalette.color(category.colorKey)
        let isSelected = selection == category.id
        return Button {
            choose(category.id)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: category.iconKey)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(Color.PrimaryText)
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(tint.opacity(isSelected ? 0.4 : 0.15), in: Capsule())
            .overlay {
                if isSelected {
                    Capsule().strokeBorder(tint, lineWidth: 2)
                }
            }
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.95))
    }

    // MARK: Data

    private var isTopLevelOnly: Bool {
        if case let .target(_, topLevelOnly) = context {
            return topLevelOnly
        }
        return false
    }

    private var excluded: Set<UUID> {
        if case let .target(excluded, _) = context {
            return excluded
        }
        return []
    }

    /// Visible categories (DI-09), plus the current selection even if it is hidden.
    private func isListed(_ category: CategoryItem) -> Bool {
        guard !excluded.contains(category.id), !excluded.contains(category.parentID ?? UUID()) else { return false }
        return !category.isHidden || category.id == selection
    }

    private var topLevel: [CategoryItem] {
        store.categories(parent: nil, includeHidden: true).filter(isListed)
    }

    private func children(of parentID: UUID) -> [CategoryItem] {
        guard !isTopLevelOnly, let parent = store.category(parentID), !parent.isHidden || parent.id == selection else { return [] }
        return store.categories(parent: parentID, includeHidden: true).filter(isListed)
    }

    private var selectable: [CategoryItem] {
        topLevel.flatMap { [$0] + children(of: $0.id) }
    }

    private func choose(_ id: UUID) {
        selection = id
        dismiss()
    }
}

/// A row that shows the chosen category and opens C01.
struct CategoryField: View {
    @Binding var selection: UUID?
    var context: CategoryPicker.Context = .general
    var placeholder = "Chọn danh mục"
    var isError = false

    @Environment(AppData.self) private var store
    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: 12) {
                if let category = store.category(selection) {
                    CategoryIcon(iconKey: category.iconKey, colorKey: category.colorKey, size: 34)
                    Text(path(category))
                        .font(.app(.body, weight: .semibold))
                        .foregroundStyle(Color.PrimaryText)
                } else {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .foregroundStyle(isError ? Color.AlertRed : Color.SubtitleText)
                    Text(placeholder)
                        .font(.app(.body, weight: .medium))
                        .foregroundStyle(isError ? Color.AlertRed : Color.SubtitleText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.SubtitleText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isPicking) {
            CategoryPicker(selection: $selection, context: context)
        }
    }

    private func path(_ category: CategoryItem) -> String {
        guard let parent = store.category(category.parentID) else { return category.name }
        return "\(parent.name) › \(category.name)"
    }
}
