//
//  TransactionCategoryPicker.swift
//  dime
//
//  Created by Rafael Soh on 20/11/23.
//

//  chi: takes `PickerCategory` values instead of Dime's Core Data `Category`.
//  The sheet receives its categories and an edit callback rather than fetching and opening Dime's CategoryView.
//

import Foundation
import SwiftUI

extension PickerCategory {
    var tokenColour: Color {
        income ? Color.IncomeGreen : Color(hex: wrappedColour)
    }
}

struct CategoryToken: View {
    let category: PickerCategory?
    let isError: Bool
    let shake: Bool
    let action: () -> Void

    var colour: Color {
        if isError {
            return Color.AlertRed
        } else if let category {
            return category.tokenColour
        } else {
            return Color.SubtitleText.opacity(0.6)
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let category {
                    Text(category.wrappedEmoji)
                    Text(category.wrappedName)
                        .lineLimit(1)
                } else {
                    Text("Category")
                        .lineLimit(1)
                }
            }
            .font(.app(.body, weight: .semibold))
            .foregroundColor(colour)
            .padding(.vertical, 11)
            .padding(.horizontal, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .offset(x: shake ? -5 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.map { Text("Category") + Text(", ") + Text($0.wrappedName) } ?? Text("Choose category"))
        .accessibilityAddTraits(.isButton)
    }
}

struct CategoryPickerSheet: View {
    @Binding var category: PickerCategory?
    let income: Bool
    private var allowsNone = false
    private var title: LocalizedStringKey?
    private var overall: Binding<Bool>?

    private let categories: [PickerCategory]
    /// Opens category management. No edit button when nil.
    private let onEditCategories: (() -> Void)?
    private var allowsEditing: Bool { onEditCategories != nil }

    @Environment(\.dismiss) var dismiss
    @State private var bodyHeight: CGFloat = 0
    @State private var isExpanded = false

    private let headerHeight: CGFloat = 64
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        if #available(iOS 16.0, *) {
            content
                .presentationDetents(detents, selection: detentSelection)
                .presentationDragIndicator(.hidden)
        } else {
            content
        }
    }

    private var estimatedBodyHeight: CGFloat {
        guard showsGrid else { return 160 }

        let tileCount = categories.count + (overall == nil ? 0 : 1) + (allowsNone ? 1 : 0)
        let rows = CGFloat((tileCount + columns.count - 1) / columns.count)
        return 12 + rows * 84 + (rows - 1) * 10 + 16
    }

    private var fittedHeight: CGFloat {
        headerHeight + (bodyHeight > 0 ? bodyHeight : estimatedBodyHeight)
    }

    @available(iOS 16.0, *)
    private var compactDetent: PresentationDetent {
        fittedHeight <= UIScreen.main.bounds.height * 0.6 ? .height(fittedHeight) : .medium
    }

    @available(iOS 16.0, *)
    private var detents: Set<PresentationDetent> {
        [compactDetent, .large]
    }

    @available(iOS 16.0, *)
    private var detentSelection: Binding<PresentationDetent> {
        Binding {
            isExpanded ? .large : compactDetent
        } set: { newValue in
            isExpanded = newValue == .large
        }
    }

    var content: some View {
        Group {
            if showsGrid {
                categoryList
            } else {
                emptyState
            }
        }
        .tabHeader {
            HStack {
                GlassIconButton(systemName: "xmark", accessibilityLabel: "Close") {
                    dismiss()
                }
                .hiddenInSideBar()

                Spacer()

                if let onEditCategories {
                    GlassIconButton(systemName: "pencil", accessibilityLabel: "Edit Categories") {
                        onEditCategories()
                    }
                    .hiddenInSideBar()
                }
            }
            .frame(height: 44)
            .overlay {
                CategoryEditorTitle(title: title ?? (income ? "Income Category" : "Expense Category"))
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .sheetBackground()
        .onPreferenceChange(CategorySheetBodyHeightKey.self) { height in
            bodyHeight = height
        }
        .sideBarSheet {
            SideBarCloseItem { dismiss() }
            ToolbarItem(placement: .topBarTrailing) {
                if let onEditCategories {
                    Button {
                        onEditCategories()
                    } label: {
                        Label("Edit Categories", systemImage: "pencil")
                    }
                }
            }
        }
    }

    var categoryList: some View {
        ScrollView(showsIndicators: false) {
            CategoryTileGrid(categories: categories, category: $category, overall: overall, noneIncome: allowsNone ? income : nil) {
                dismiss()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 16)
            .measureCategorySheetBody()
        }
    }

    private var showsGrid: Bool {
        !categories.isEmpty || overall != nil
    }

    var emptyState: some View {
        VStack(spacing: 16) {
            Text(income ? LocalizedStringKey("no_income_categories") : LocalizedStringKey("no_expense_categories"))
                .font(.app(.body, weight: .medium))
                .foregroundColor(Color.SubtitleText)
                .multilineTextAlignment(.center)

            if let onEditCategories {
                NewCategoryCapsule {
                    onEditCategories()
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .measureCategorySheetBody()
        .frame(maxHeight: .infinity)
    }

    /// `allowsNone` adds a No Category tile, for transactions that can be left uncategorised.
    /// `categories` are shown in the order given. `allowsNone` adds a No Category tile.
    /// Passing `overall` adds an Everything tile, as Dime's budget picker did.
    init(
        category: Binding<PickerCategory?>,
        categories: [PickerCategory],
        income: Bool = false,
        title: LocalizedStringKey? = nil,
        allowsNone: Bool = false,
        overall: Binding<Bool>? = nil,
        onEditCategories: (() -> Void)? = nil
    ) {
        _category = category
        self.categories = categories
        self.income = income
        self.title = title
        self.allowsNone = allowsNone
        self.overall = overall
        self.onEditCategories = onEditCategories
    }
}

struct NewCategoryCapsule: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.app(.subheadline, weight: .semibold))
                Text("New Category")
                    .font(.app(.body, weight: .semibold))
            }
            .foregroundColor(Color.PrimaryText)
            .padding(.horizontal, 18)
            .frame(height: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassBackground(in: Capsule(), tint: Color.glassTint)
    }
}

/// The 3-column grid of tinted category tiles, or a horizontally scrolling grid of `rows` rows of the same tiles.
/// Passing `overall` adds a leading Everything tile; passing `noneIncome` adds a leading No Category tile;
/// passing `onAdd` adds a trailing New Category tile.
struct CategoryTileGrid<Categories: RandomAccessCollection>: View where Categories.Element == PickerCategory {
    let categories: Categories
    @Binding var category: PickerCategory?
    var overall: Binding<Bool>?
    /// Whether the No Category tile is for income, or nil for no such tile.
    var noneIncome: Bool?
    var rows: Int?
    var onAdd: (() -> Void)?
    let onSelect: () -> Void

    static var tileHeight: CGFloat { 84 }
    static var spacing: CGFloat { 10 }

    /// Matches a tile's width in the 3-column grid laid out with 20pt page margins.
    static var rowTileWidth: CGFloat {
        (UIScreen.main.bounds.width - 40 - spacing * 2) / 3
    }

    /// A horizontal strip stays one row until it has more than six selectable tiles.
    static func scrollingRows(selectableCount: Int) -> Int {
        selectableCount > 6 ? 2 : 1
    }

    static func scrollingHeight(rows: Int) -> CGFloat {
        tileHeight * CGFloat(rows) + spacing * CGFloat(rows - 1)
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: CategoryTileGrid.spacing), count: 3)
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    init(categories: Categories, category: Binding<PickerCategory?>, overall: Binding<Bool>? = nil, noneIncome: Bool? = nil, rows: Int? = nil, onAdd: (() -> Void)? = nil, onSelect: @escaping () -> Void) {
        self.categories = categories
        _category = category
        self.overall = overall
        self.noneIncome = noneIncome
        self.rows = rows
        self.onAdd = onAdd
        self.onSelect = onSelect
    }

    var body: some View {
        if let rows {
            LazyHGrid(rows: Array(repeating: GridItem(.fixed(Self.tileHeight), spacing: Self.spacing), count: rows), spacing: Self.spacing) {
                Group {
                    tiles
                }
                .frame(width: Self.rowTileWidth)
            }
        } else {
            LazyVGrid(columns: columns, spacing: Self.spacing) {
                tiles
            }
        }
    }

    @ViewBuilder var tiles: some View {
        if let overall {
            everythingTile(overall)
        }

        if let noneIncome {
            noneTile(income: noneIncome)
        }

        ForEach(categories) { item in
            categoryTile(item)
        }

        if let onAdd {
            addTile(onAdd)
        }
    }

    func categoryTile(_ item: PickerCategory) -> some View {
        let isSelected = item == category && overall?.wrappedValue != true

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            category = item
            overall?.wrappedValue = false
            onSelect()
        } label: {
            VStack(spacing: 6) {
                Text(item.wrappedEmoji)
                    .font(.system(.title2))

                Text(item.wrappedName)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundColor(Color.PrimaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .truncationMode(.tail)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: Self.tileHeight)
            .background(shape.fill(item.tokenColour.opacity(isSelected ? 0.45 : 0.25)))
            .overlay {
                if isSelected {
                    shape.strokeBorder(item.tokenColour, lineWidth: 2)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.96))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.wrappedName)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    func everythingTile(_ overall: Binding<Bool>) -> some View {
        let isSelected = overall.wrappedValue

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            overall.wrappedValue = true
            category = nil
            onSelect()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.app(.title2))
                    .foregroundColor(Color.PrimaryText)

                Text("Everything")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundColor(Color.PrimaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: Self.tileHeight)
            .background(shape.fill(Color.PrimaryText.opacity(isSelected ? 0.2 : 0.08)))
            .overlay {
                if isSelected {
                    shape.strokeBorder(Color.PrimaryText, lineWidth: 2)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.96))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Everything, overall budget")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    func noneTile(income: Bool) -> some View {
        let isSelected = category == nil
        let tint = Color(hex: Uncategorised.colour)

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            category = nil
            onSelect()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: Uncategorised.symbol(income: income))
                    .font(.app(.title2, weight: .semibold))
                    .foregroundColor(Color.PrimaryText)

                Text("category-picker-none")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundColor(Color.PrimaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: Self.tileHeight)
            .background(shape.fill(tint.opacity(isSelected ? 0.45 : 0.25)))
            .overlay {
                if isSelected {
                    shape.strokeBorder(tint, lineWidth: 2)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.96))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("No Category")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    func addTile(_ action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.app(.title2, weight: .medium))
                    .foregroundColor(Color.SubtitleText)

                Text("New")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundColor(Color.SubtitleText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: Self.tileHeight)
            .overlay(shape.strokeBorder(Color.SubtitleText.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
            .contentShape(shape)
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.96))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("New Category")
        .accessibilityAddTraits(.isButton)
    }
}

private struct CategorySheetBodyHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private extension View {
    func measureCategorySheetBody() -> some View {
        background {
            GeometryReader { proxy in
                Color.clear.preference(key: CategorySheetBodyHeightKey.self, value: proxy.size.height)
            }
        }
    }
}
