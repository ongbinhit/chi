import ChiData
import ChiDomain
import SwiftUI

/// W09-04 Thêm / sửa danh mục — docs/sd/02-screens.md.
struct CategoryEditorScreen: View {
    enum Mode: Identifiable, Hashable {
        case add(parentID: UUID?)
        case edit(UUID)

        var id: String {
            switch self {
            case let .add(parentID): "add-\(parentID?.uuidString ?? "top")"
            case let .edit(id): "edit-\(id.uuidString)"
            }
        }
    }

    let mode: Mode
    var onDelete: (CategoryItem) -> Void = { _ in }
    var onMerge: (CategoryItem) -> Void = { _ in }

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var parentID: UUID?
    @State private var iconKey = CategoryIcons.all[0]
    @State private var colorKey = CategoryPalette.keys[0]
    @State private var isFavorite = false
    @State private var isHidden = false
    @State private var original: CategoryItem?
    @State private var hasLoaded = false
    @State private var isConfirmingDiscard = false

    private let iconColumns = [GridItem(.adaptive(minimum: 44), spacing: 10)]
    private let colorColumns = [GridItem(.adaptive(minimum: 36), spacing: 12)]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    preview
                }
                .listRowBackground(Color.clear)

                Section("Tên danh mục") {
                    TextField("Ví dụ: Ăn trưa", text: $name)
                        .font(.app(.body))
                    if let error = nameError {
                        Text(error.text)
                            .font(.app(.footnote, weight: .medium))
                            .foregroundStyle(Color.AlertRed)
                    }
                }

                if !hasChildren {
                    Section("Danh mục cha") {
                        Picker("Danh mục cha", selection: $parentID) {
                            Text("Không có").tag(UUID?.none)
                            ForEach(store.categories(parent: nil, includeHidden: true).filter { $0.id != original?.id }) { category in
                                Text(category.name).tag(Optional(category.id))
                            }
                        }
                        .onChange(of: parentID) { _, newValue in
                            // BR-DM-04: a new subcategory starts with its parent's colour.
                            if original == nil, let parent = store.category(newValue) {
                                colorKey = parent.colorKey
                            }
                        }
                    }
                }

                Section("Biểu tượng") {
                    LazyVGrid(columns: iconColumns, spacing: 10) {
                        ForEach(CategoryIcons.all, id: \.self) { icon in
                            Button {
                                iconKey = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(iconKey == icon ? Color.onLime : Color.PrimaryText)
                                    .frame(width: 44, height: 44)
                                    .background(iconKey == icon ? Color.lime : Color.TertiaryBackground.opacity(0.4), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(icon)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section("Màu sắc") {
                    LazyVGrid(columns: colorColumns, spacing: 12) {
                        ForEach(CategoryPalette.keys, id: \.self) { key in
                            Button {
                                colorKey = key
                            } label: {
                                Circle()
                                    .fill(CategoryPalette.color(key))
                                    .frame(width: 36, height: 36)
                                    .overlay {
                                        if colorKey == key {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section {
                    Toggle("Yêu thích", isOn: $isFavorite)
                        .tint(Color.lime)
                    if original != nil {
                        Toggle("Ẩn danh mục", isOn: $isHidden)
                            .tint(Color.lime)
                    }
                } footer: {
                    Text("Danh mục yêu thích được ưu tiên khi chuyển khoản. Danh mục ẩn không hiện khi tạo giao dịch mới nhưng vẫn giữ trong lịch sử và thống kê.")
                }

                if let original {
                    Section {
                        Button("Gộp vào…") {
                            dismiss()
                            onMerge(original)
                        }
                        Button("Xóa danh mục", role: .destructive) {
                            dismiss()
                            onDelete(original)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .navigationTitle(original?.name ?? "Danh mục mới")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") {
                        if hasChanges { isConfirmingDiscard = true } else { dismiss() }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu", action: save)
                        .fontWeight(.semibold)
                        .disabled(trimmedName.isEmpty || nameError != nil)
                }
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .confirmationSheet(
            isPresented: $isConfirmingDiscard,
            title: LocalizedStringKey(AppConfirmation.discardChanges.title),
            message: LocalizedStringKey(AppConfirmation.discardChanges.message),
            destructiveTitle: LocalizedStringKey(AppConfirmation.discardChanges.actionTitle)
        ) {
            dismiss()
        }
        .onAppear(perform: load)
    }

    private var preview: some View {
        VStack(spacing: 8) {
            CategoryIcon(iconKey: iconKey, colorKey: colorKey, size: 64)
            Text(trimmedName.isEmpty ? "Danh mục mới" : trimmedName)
                .font(.app(.headline))
                .foregroundStyle(Color.PrimaryText)
            if let parent = store.category(parentID) {
                Text("Thuộc \(parent.name)")
                    .font(.app(.caption))
                    .foregroundStyle(Color.SubtitleText)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: State

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasChildren: Bool {
        original.map { store.hasChildren($0.id) } ?? false
    }

    /// BR-DM-01, shown while typing (MSG-E11).
    private var nameError: AppMessage? {
        do {
            _ = try CategoryRules.validatedName(name, parentID: parentID, excluding: original?.id, in: store.categories)
            return nil
        } catch {
            return AppMessage(error)
        }
    }

    private var hasChanges: Bool {
        guard let original else { return !trimmedName.isEmpty }
        return trimmedName != original.name || parentID != original.parentID || iconKey != original.iconKey || colorKey != original.colorKey || isFavorite != original.isFavorite || isHidden != original.isHidden
    }

    private func load() {
        guard !hasLoaded else { return }
        hasLoaded = true
        switch mode {
        case let .add(parent):
            parentID = parent
            if let parentCategory = store.category(parent) {
                colorKey = parentCategory.colorKey
            }
        case let .edit(id):
            guard let category = store.category(id) else { return }
            original = category
            name = category.name
            parentID = category.parentID
            iconKey = category.iconKey
            colorKey = category.colorKey
            isFavorite = category.isFavorite
            isHidden = category.isHidden
        }
    }

    /// BR-DM-01..05 through the repository; hiding is checked on its own (DI-08).
    private func save() {
        do {
            let saved = try store.save(CategoryDraft(id: original?.id, name: name, parentID: parentID, iconKey: iconKey,
                                                     colorKey: colorKey, isFavorite: isFavorite))
            if saved.isHidden != isHidden {
                try store.setHidden(saved.id, isHidden)
            }
            dismiss()
        } catch {
            router.show(error: error)
        }
    }
}
