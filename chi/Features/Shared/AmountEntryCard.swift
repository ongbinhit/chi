import ChiDomain
import Observation
import SwiftUI

/// State shared by the amount card and the calculator keypad on W03 and W05.
@MainActor
@Observable
final class AmountInput {
    var amount: Int64?
    var expression = AmountExpression()
    var isEditing = false
    var showsError = false

    var isValid: Bool { (amount ?? 0) > 0 }

    /// Starts with `amount`; opens the keypad straight away when there is none.
    func load(_ amount: Int64?) {
        self.amount = amount
        expression = AmountExpression(amount: amount)
        isEditing = amount == nil
    }

    func begin() {
        expression = AmountExpression(amount: amount)
        withAnimation(.snappy) { isEditing = true }
    }

    /// ✓ on the keypad: keeps a positive result, otherwise stays open with MSG-E09.
    func commit() {
        expression.evaluate()
        if expression.isEmpty {
            amount = nil
        } else if let value = expression.result, value > 0 {
            amount = value
            showsError = false
        } else {
            showsError = true
            return
        }
        withAnimation(.snappy) { isEditing = false }
    }

    /// The note took focus, so the keypad gives way: a valid result is kept as with ✓, anything else is dropped.
    func endEditing() {
        guard isEditing else { return }
        commit()
        guard isEditing else { return }
        showsError = false
        withAnimation(.snappy) { isEditing = false }
    }
}

/// The amount, the focus of W03 and W05: large and centred, without a frame. Tapping opens the calculator keypad,
/// which the screen shows in its bottom inset; a lime bar under the number marks editing.
struct AmountEntryCard: View {
    let entry: AmountInput

    var body: some View {
        let shown = entry.isEditing ? (entry.expression.result ?? 0) : (entry.amount ?? 0)
        Button {
            if entry.isEditing { entry.commit() } else { entry.begin() }
        } label: {
            VStack(spacing: 6) {
                Text(entry.isEditing && entry.expression.hasOperator ? entry.expression.display : " ")
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(Color.SubtitleText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(Money(shown).formattedNumber)
                        .font(.app(size: 56, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(shown < 0 ? Color.AlertRed : Color.PrimaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text("₫")
                        .font(.app(size: 28, weight: .semibold))
                        .foregroundStyle(Color.SubtitleText)
                }
                Capsule()
                    .fill(Color.lime)
                    .frame(width: 44, height: 4)
                    .opacity(entry.isEditing ? 1 : 0)
                if entry.showsError {
                    Text(AppMessage.invalidAmount.text)
                        .font(.app(.footnote, weight: .medium))
                        .foregroundStyle(Color.AlertRed)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Số tiền")
        .accessibilityValue(Money(shown).formatted)
        .accessibilityHint("Mở bàn phím số")
    }
}

/// The bottom inset of W03 and W05: the keypad while editing the amount, otherwise the main button.
struct AmountEntryBottomBar<Action: View>: View {
    @Bindable var entry: AmountInput
    @ViewBuilder var action: Action

    var body: some View {
        Group {
            if entry.isEditing {
                AmountCalculatorPad(expression: $entry.expression, onDone: entry.commit)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                action
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.PrimaryBackground)
    }
}

/// The note on W03 and W05: one line that grows to two. Only one keyboard shows at a time: focusing the note closes
/// the amount keypad, and opening the keypad puts the text keyboard away.
struct NoteCard: View {
    @Binding var note: String
    let amountEntry: AmountInput

    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("Ghi chú", text: $note, axis: .vertical)
            .focused($isFocused)
            .onChange(of: isFocused) { _, focused in
                if focused { amountEntry.endEditing() }
            }
            .onChange(of: amountEntry.isEditing) { _, editing in
                if editing { isFocused = false }
            }
            .font(.app(.body))
            .lineLimit(1 ... 2)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(Color.SecondaryBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .onChange(of: note) { _, newValue in
                if newValue.count > 200 { note = String(newValue.prefix(200)) }
            }
    }
}
