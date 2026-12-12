import SwiftUI

/// A whole-đồng amount field: digits only, grouped with dots as you type, at most 13 digits (BR-PAY-01).
struct AmountTextField: View {
    @Binding var amount: Int64?
    var font: Font = .app(.largeTitle, weight: .bold)
    /// Centres the amount; the field grows with what is typed.
    var centered = false

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            TextField("0", text: $text)
                .font(font)
                .monospacedDigit()
                .keyboardType(.numberPad)
                .focused($isFocused)
                .foregroundStyle(Color.PrimaryText)
                .fixedSize(horizontal: centered, vertical: false)
                .onChange(of: text) { _, newValue in
                    let digits = String(newValue.filter(\.isNumber).prefix(13))
                    let value = Int64(digits)
                    if amount != value {
                        amount = value
                    }
                    let formatted = value.map(Self.group) ?? ""
                    if formatted != newValue {
                        text = formatted
                    }
                }
            Text("₫")
                .font(.app(.title2, weight: .semibold))
                .foregroundStyle(Color.SubtitleText)
        }
        .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
        .onAppear {
            text = amount.map(Self.group) ?? ""
        }
        .onChange(of: amount) { _, newValue in
            let formatted = newValue.map(Self.group) ?? ""
            if formatted != text {
                text = formatted
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Xong") { isFocused = false }
            }
        }
    }

    private static func group(_ value: Int64) -> String {
        let digits = String(value)
        var grouped = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 {
                grouped.append(".")
            }
            grouped.append(digit)
        }
        return grouped
    }
}
