import ChiData
import ChiDomain
import SwiftUI

/// W05 Thêm / sửa khoản chi — docs/sd/02-screens.md. Same layout as W03 without the recipient: the amount leads, with
/// the date as small chips under it. One note field stands for both name and note; lists show its first line (BR-FMT-04).
struct TransactionFormScreen: View {
    enum Mode: Equatable {
        case add
        case edit(UUID)
    }

    let mode: Mode
    /// Called after a new expense is saved, so W02's "Ghi tay" can close the scanner too.
    var onSaved: (() -> Void)? = nil
    /// What W10 read from a receipt, filled in when adding (BR-RCP-05).
    var prefill: ManualPrefill? = nil
    /// Closes the screen where `dismiss` cannot: in the share extension (W10) it is the root, not a presented sheet.
    var close: (() -> Void)? = nil

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    @State private var amountEntry = AmountInput()
    @State private var categoryID: UUID?
    @State private var date = Date.now
    @State private var note = ""
    @State private var original: TransactionItem?
    @State private var showsErrors = false
    @State private var isConfirmingDiscard = false
    @State private var hasLoaded = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 4) {
                        AmountEntryCard(entry: amountEntry)
                        dateChips
                    }
                    CategoryQuickGrid(selection: $categoryID, isError: showsErrors && categoryID == nil)
                    NoteCard(note: $note, amountEntry: amountEntry)
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .safeAreaInset(edge: .bottom) {
                AmountEntryBottomBar(entry: amountEntry) {
                    Button("Lưu khoản chi", action: save)
                        .buttonStyle(.chiPrimary)
                        .disabled(!isValid)
                }
            }
            .navigationTitle(isEditing ? "Sửa khoản chi" : "Thêm khoản chi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy", action: cancel)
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
            finish()
        }
        .onAppear(perform: load)
    }

    /// The date is secondary, so it sits under the amount as the system's small time and date chips.
    private var dateChips: some View {
        HStack(spacing: 8) {
            Image(systemName: "calendar")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.SubtitleText)
                .accessibilityHidden(true)
            // BR-TXN-02: no dates in the future.
            DatePicker("Ngày", selection: $date, in: ...Date.now)
                .labelsHidden()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: State

    private var isEditing: Bool { mode != .add }

    private var isValid: Bool {
        amountEntry.isValid && categoryID != nil
    }

    private var hasChanges: Bool {
        guard let original else {
            return amountEntry.amount != prefill?.amount?.dong || categoryID != nil || note != (prefill?.note ?? "")
        }
        return amountEntry.amount != original.amount.dong || categoryID != original.categoryID
            || note != Self.mergedNote(original) || date != original.occurredAt
    }

    private func load() {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard case let .edit(id) = mode, let item = store.transaction(id)?.item else {
            amountEntry.load(prefill?.amount?.dong)
            if let prefill {
                date = prefill.occurredAt
                note = prefill.note
            }
            return
        }
        original = item
        amountEntry.load(item.amount.dong)
        categoryID = item.categoryID
        date = item.occurredAt
        note = Self.mergedNote(item)
    }

    /// Older records may have both a name and a note; editing shows them in the one field.
    private static func mergedNote(_ item: TransactionItem) -> String {
        [item.title, item.note].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    private func finish() {
        if let close {
            close()
        } else {
            dismiss()
        }
    }

    private func cancel() {
        if hasChanges {
            isConfirmingDiscard = true
        } else {
            finish()
        }
    }

    private func save() {
        guard let amount = amountEntry.amount, amount > 0, let categoryID else {
            withAnimation { showsErrors = true }
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return
        }
        let draft = ManualDraft(amount: Money(amount), occurredAt: date, categoryID: categoryID, note: note)
        do {
            if let original {
                // BR-TXN-03: the repository clears the old title, now part of the note.
                try store.update(original.id, with: draft)
            } else {
                // BR-TXN-01, then BR-BUD-03 for an expense in this month.
                let month = StatsPeriod.containing(.now, kind: .month).interval
                let before = store.total(in: month)
                try store.addManual(draft)
                let after = month.containsHalfOpen(date) ? before + draft.amount : before
                router.show(AppMessage.afterRecording(before: before, after: after, budget: store.monthlyBudget))
                onSaved?()
            }
            finish()
        } catch {
            router.show(error: error)
        }
    }
}

/// The fields W10 fills in on W05 from a receipt; anything it could not read is nil or empty.
struct ManualPrefill {
    var amount: Money?
    var occurredAt: Date
    var note: String
}
