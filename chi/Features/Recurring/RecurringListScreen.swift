import ChiData
import ChiDomain
import SwiftUI

/// W09-05 Chi phí định kỳ — docs/sd/02-screens.md.
struct RecurringListScreen: View {
    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var editor: RecurringEditorScreen.Mode?

    var body: some View {
        List {
            if store.recurring.isEmpty {
                EmptyStateView(systemImage: "arrow.triangle.2.circlepath", title: "Chưa có chi phí định kỳ nào")
                    .frame(height: 240)
                    .listRowBackground(Color.clear)
            }
            Section {
                ForEach(store.recurring) { item in
                    row(item)
                }
            } footer: {
                if !store.recurring.isEmpty {
                    Text("Đến hạn, chi. tự ghi nhận một khoản chi.")
                }
            }
            .listRowBackground(Color.SecondaryBackground)
        }
        .chiListStyle()
        .navigationTitle("Chi phí định kỳ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editor = .add
                } label: {
                    Label("Thêm", systemImage: "plus")
                }
            }
        }
        .sheet(item: $editor) { mode in
            RecurringEditorScreen(mode: mode)
        }
    }

    private func row(_ item: RecurringItem) -> some View {
        HStack(spacing: 12) {
            Button {
                editor = .edit(item.id)
            } label: {
                HStack(spacing: 12) {
                    if let category = store.category(item.categoryID) {
                        CategoryIcon(iconKey: category.iconKey, colorKey: category.colorKey)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.app(.body, weight: .semibold))
                            .foregroundStyle(item.isActive ? Color.PrimaryText : Color.SubtitleText)
                        Text("\(item.amount.formatted) · \(item.frequency.title)")
                            .font(.app(.subheadline))
                            .foregroundStyle(Color.SubtitleText)
                        Text("Đến hạn \(DisplayFormat.date(item.nextDueDate))")
                            .font(.app(.caption))
                            .foregroundStyle(Color.SubtitleText)
                    }
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Toggle("Bật", isOn: Binding(
                get: { item.isActive },
                set: { isOn in
                    do { try store.setActive(item.id, isOn) } catch { router.show(error: error) }
                }
            ))
            .labelsHidden()
            .tint(Color.lime)
        }
    }
}

/// W09-06 Thêm / sửa chi phí định kỳ — docs/sd/02-screens.md.
struct RecurringEditorScreen: View {
    enum Mode: Identifiable, Hashable {
        case add
        case edit(UUID)

        var id: String {
            switch self {
            case .add: "add"
            case let .edit(id): id.uuidString
            }
        }
    }

    let mode: Mode

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var amount: Int64?
    @State private var categoryID: UUID?
    @State private var frequency: Frequency = .monthly
    @State private var startDate = Date.now
    @State private var note = ""
    @State private var original: RecurringItem?
    @State private var hasLoaded = false
    @State private var isDeleting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Tên, ví dụ: Tiền nhà", text: $title)
                        .font(.app(.body))
                    AmountTextField(amount: $amount, font: .app(.title2, weight: .bold))
                }
                Section {
                    CategoryField(selection: $categoryID)
                }
                Section {
                    Picker("Chu kỳ", selection: $frequency) {
                        ForEach(Frequency.allCases, id: \.self) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    DatePicker("Ngày bắt đầu", selection: $startDate, displayedComponents: .date)
                }
                Section {
                    TextField("Ghi chú", text: $note, axis: .vertical)
                        .lineLimit(1 ... 4)
                }
                if original != nil {
                    Section {
                        Button("Xóa chi phí định kỳ", role: .destructive) {
                            isDeleting = true
                        }
                    } footer: {
                        Text("Các giao dịch đã tạo trước đó vẫn được giữ lại.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .navigationTitle(original == nil ? "Chi phí định kỳ mới" : "Sửa chi phí định kỳ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu", action: save)
                        .fontWeight(.semibold)
                        .disabled(!isValid)
                }
            }
            .confirmationSheet(
                isPresented: $isDeleting,
                title: "Xóa chi phí định kỳ này?",
                message: "Các giao dịch đã tạo trước đó vẫn được giữ lại.",
                destructiveTitle: "Xóa"
            ) {
                // DI-05: generated transactions stay.
                if let original {
                    do { try store.deleteRecurring(original.id) } catch { router.show(error: error) }
                }
                dismiss()
            }
        }
        .onAppear(perform: load)
    }

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && (amount ?? 0) > 0 && categoryID != nil
    }

    private func load() {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard case let .edit(id) = mode, let item = store.recurring.first(where: { $0.id == id }) else { return }
        original = item
        title = item.title
        amount = item.amount.dong
        categoryID = item.categoryID
        frequency = item.frequency
        startDate = item.startDate
        note = item.note ?? ""
    }

    private func save() {
        guard let amount, let categoryID else { return }
        // BR-REC-04: the repository works out the next due date.
        let draft = RecurringDraft(id: original?.id, title: title, amount: Money(amount), categoryID: categoryID,
                                   frequency: frequency, startDate: startDate, note: note)
        do {
            try store.save(draft)
            dismiss()
        } catch {
            router.show(error: error)
        }
    }
}
