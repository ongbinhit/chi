import ChiDomain
import SwiftUI

/// C02 Bộ lọc giao dịch — docs/sd/02-screens.md.
struct TransactionFilterSheet: View {
    @Binding var filter: TransactionFilter

    @Environment(AppData.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: TransactionFilter
    @State private var isCustom: Bool
    @State private var customFrom: Date
    @State private var customTo: Date

    init(filter: Binding<TransactionFilter>) {
        _filter = filter
        _draft = State(initialValue: filter.wrappedValue)
        let now = Date.now
        if case let .range(period) = filter.wrappedValue.period {
            _isCustom = State(initialValue: true)
            _customFrom = State(initialValue: period.interval.start)
            _customTo = State(initialValue: period.interval.end.addingTimeInterval(-1))
        } else {
            _isCustom = State(initialValue: false)
            _customFrom = State(initialValue: Calendar.chi.date(byAdding: .day, value: -7, to: now) ?? now)
            _customTo = State(initialValue: now)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Thời gian") {
                    ForEach(TransactionFilter.Period.presets, id: \.self) { period in
                        checkRow(period.title(), isOn: !isCustom && draft.period == period) {
                            isCustom = false
                            draft.period = period
                        }
                    }
                    checkRow("Tùy chọn", isOn: isCustom) {
                        isCustom = true
                    }
                    if isCustom {
                        DatePicker("Từ ngày", selection: $customFrom, in: ...Date.now, displayedComponents: .date)
                        DatePicker("Đến ngày", selection: $customTo, in: customFrom ... Date.now, displayedComponents: .date)
                    }
                }

                Section("Danh mục") {
                    ForEach(store.categories(parent: nil, includeHidden: true)) { parent in
                        categoryRow(parent, indent: false)
                        ForEach(store.categories(parent: parent.id, includeHidden: true)) { child in
                            categoryRow(child, indent: true)
                        }
                    }
                }
            }
            .chiListStyle()
            .navigationTitle("Bộ lọc")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đặt lại") {
                        draft = .default
                        isCustom = false
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Áp dụng") {
                        if isCustom {
                            draft.period = .range(StatsPeriod.custom(from: customFrom, to: customTo))
                        }
                        filter = draft
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func checkRow(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.app(.body))
                    .foregroundStyle(Color.PrimaryText)
                Spacer()
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.PrimaryText)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func categoryRow(_ category: CategoryItem, indent: Bool) -> some View {
        let parentSelected = category.parentID.map(draft.categoryIDs.contains) ?? false
        let isOn = draft.categoryIDs.contains(category.id) || parentSelected
        return Button {
            draft.categoryIDs.formSymmetricDifference([category.id])
        } label: {
            HStack(spacing: 12) {
                CategoryIcon(iconKey: category.iconKey, colorKey: category.colorKey, size: 30)
                Text(category.name)
                    .font(.app(.body))
                    .foregroundStyle(Color.PrimaryText)
                if category.isHidden {
                    Badge(text: "Đã ẩn")
                }
                Spacer()
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(parentSelected ? Color.SubtitleText : Color.PrimaryText)
                }
            }
            .padding(.leading, indent ? 28 : 0)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(parentSelected)
    }
}
