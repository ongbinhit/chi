import ChiData
import ChiDomain
import SwiftUI

/// W09-03 Danh mục — docs/sd/02-screens.md, docs/category-management-spec.md.
struct CategoryListScreen: View {
    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var editor: CategoryEditorScreen.Mode?
    @State private var deleting: CategoryItem?
    @State private var confirmingDelete: CategoryItem?
    @State private var merging: CategoryItem?
    @State private var isConfirmingRestore = false
    @State private var expanded: Set<UUID> = []
    @State private var showsHidden = false
    @State private var editMode: EditMode = .inactive

    var body: some View {
        @Bindable var store = store
        let topLevel = store.sortedCategories(parent: nil, hidden: false)
        let hidden = store.categories.filter(\.isHidden)

        List {
            Section {
                ForEach(topLevel) { parent in
                    let children = store.sortedCategories(parent: parent.id, hidden: false)
                    if children.isEmpty {
                        row(parent)
                    } else {
                        DisclosureGroup(isExpanded: expansion(parent.id)) {
                            ForEach(children) { child in
                                row(child)
                            }
                            .onMove { move(parent: parent.id, from: $0, to: $1) }
                            .moveDisabled(store.categorySortMode != .manual)
                        } label: {
                            row(parent)
                        }
                    }
                }
                .onMove { move(parent: nil, from: $0, to: $1) }
                .moveDisabled(store.categorySortMode != .manual)
            } header: {
                Text("\(topLevel.count) danh mục chi tiêu")
                    .textCase(nil)
            } footer: {
                if store.categorySortMode != .manual {
                    Text("Chọn Sắp xếp › Thủ công để kéo thả.")
                }
            }
            .listRowBackground(Color.SecondaryBackground)

            if !hidden.isEmpty {
                Section {
                    DisclosureGroup("Đã ẩn (\(hidden.count))", isExpanded: $showsHidden) {
                        ForEach(hidden) { category in
                            row(category)
                        }
                    }
                }
                .listRowBackground(Color.SecondaryBackground)
            }
        }
        .chiListStyle()
        .environment(\.editMode, $editMode)
        .navigationTitle("Danh mục")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Menu {
                    Picker("Sắp xếp", selection: $store.categorySortMode) {
                        ForEach(CategorySortMode.allCases, id: \.self) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                } label: {
                    Label("Sắp xếp", systemImage: "arrow.up.arrow.down")
                }
                Menu {
                    if store.categorySortMode == .manual {
                        Button(editMode.isEditing ? "Xong" : "Sửa thứ tự", systemImage: "line.3.horizontal") {
                            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                        }
                    }
                    Button("Khôi phục mặc định", systemImage: "arrow.counterclockwise") {
                        isConfirmingRestore = true
                    }
                } label: {
                    Label("Thêm", systemImage: "ellipsis.circle")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                editor = .add(parentID: nil)
            } label: {
                Label("Danh mục mới", systemImage: "plus")
            }
            .buttonStyle(.chiPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .sheet(item: $editor) { mode in
            CategoryEditorScreen(mode: mode) { category in
                requestDelete(category)
            } onMerge: { category in
                merging = category
            }
        }
        .sheet(item: $deleting) { category in
            CategoryDeleteSheet(category: category)
        }
        .sheet(item: $merging) { category in
            CategoryMergeSheet(source: category)
        }
        .confirmationSheet(
            isPresented: Binding(get: { confirmingDelete != nil }, set: { if !$0 { confirmingDelete = nil } }),
            title: LocalizedStringKey(AppConfirmation.deleteCategory(confirmingDelete?.name ?? "").title),
            message: LocalizedStringKey(AppConfirmation.deleteCategory("").message),
            destructiveTitle: "Xóa"
        ) {
            // BR-DM-07.
            if let confirmingDelete {
                do { try store.deleteCategory(confirmingDelete.id) } catch { router.show(error: error) }
            }
        }
        .confirmationSheet(
            isPresented: $isConfirmingRestore,
            title: LocalizedStringKey(AppConfirmation.restoreDefaults.title),
            message: LocalizedStringKey(AppConfirmation.restoreDefaults.message),
            destructiveTitle: LocalizedStringKey(AppConfirmation.restoreDefaults.actionTitle)
        ) {
            // BR-DM-14.
            do {
                try store.restoreDefaultCategories()
                router.show(.defaultsRestored)
            } catch {
                router.show(error: error)
            }
        }
    }

    private func row(_ category: CategoryItem) -> some View {
        Button {
            editor = .edit(category.id)
        } label: {
            HStack(spacing: 12) {
                CategoryIcon(iconKey: category.iconKey, colorKey: category.colorKey, size: 34)
                Text(category.name)
                    .font(.app(.body))
                    .foregroundStyle(category.isHidden ? Color.SubtitleText : Color.PrimaryText)
                if category.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.warning)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                requestDelete(category)
            } label: {
                Label("Xóa", systemImage: "trash")
            }
            Button {
                toggleHidden(category)
            } label: {
                Label(category.isHidden ? "Hiện" : "Ẩn", systemImage: category.isHidden ? "eye" : "eye.slash")
            }
            .tint(.gray)
        }
        .contextMenu {
            Button(category.isFavorite ? "Bỏ yêu thích" : "Yêu thích", systemImage: category.isFavorite ? "star.slash" : "star") {
                do { try store.setFavorite(category.id, !category.isFavorite) } catch { router.show(error: error) }
            }
            if category.isTopLevel {
                Button("Thêm danh mục con", systemImage: "plus") {
                    editor = .add(parentID: category.id)
                }
            }
            Button("Gộp vào…", systemImage: "arrow.triangle.merge") {
                merging = category
            }
            Button(category.isHidden ? "Hiện" : "Ẩn", systemImage: category.isHidden ? "eye" : "eye.slash") {
                toggleHidden(category)
            }
            Button("Xóa", systemImage: "trash", role: .destructive) {
                requestDelete(category)
            }
        }
    }

    private func expansion(_ id: UUID) -> Binding<Bool> {
        Binding(
            get: { expanded.contains(id) },
            set: { isOn in
                if isOn { expanded.insert(id) } else { expanded.remove(id) }
            }
        )
    }

    /// BR-DM-13: drag and drop within one parent.
    private func move(parent parentID: UUID?, from offsets: IndexSet, to destination: Int) {
        do { try store.moveCategories(parent: parentID, from: offsets, to: destination) } catch { router.show(error: error) }
    }

    /// BR-DM-05; the repository refuses hiding the last visible category (DI-08, MSG-E16).
    private func toggleHidden(_ category: CategoryItem) {
        do { try store.setHidden(category.id, !category.isHidden) } catch { router.show(error: error) }
    }

    /// BR-DM-07..09: blocked with children, W09-12 when something uses it, otherwise a plain confirmation.
    private func requestDelete(_ category: CategoryItem) {
        if store.hasChildren(category.id) {
            router.show(.hasSubcategories(category.name))
        } else if !store.usage(category.id).isEmpty {
            deleting = category
        } else {
            confirmingDelete = category
        }
    }
}
