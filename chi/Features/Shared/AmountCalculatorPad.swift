import ChiDomain
import SwiftUI

/// The amount keypad on W03: Dime's number pad keys with + − × ÷ = added.
struct AmountCalculatorPad: View {
    @Binding var expression: AmountExpression
    let onDone: () -> Void

    private enum Key: Hashable {
        case digit(Int)
        case tripleZero
        case delete
        case op(AmountExpression.Operator)
        case clear
        case equals
        case done
    }

    private let rows: [[Key]] = [
        [.digit(1), .digit(2), .digit(3), .op(.divide)],
        [.digit(4), .digit(5), .digit(6), .op(.multiply)],
        [.digit(7), .digit(8), .digit(9), .op(.subtract)],
        [.tripleZero, .digit(0), .delete, .op(.add)]
    ]

    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(rows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { key in
                        button(key)
                    }
                }
            }
            GridRow {
                button(.clear)
                button(.equals)
                button(.done)
                    .gridCellColumns(2)
            }
        }
    }

    private func button(_ key: Key) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            press(key)
        } label: {
            label(key)
                .frame(maxWidth: .infinity, minHeight: 50)
                .contentShape(shape)
        }
        .buttonStyle(BouncyButton(duration: 0.1, scale: 0.94))
        .accessibilityLabel(accessibilityName(key))
    }

    @ViewBuilder private func label(_ key: Key) -> some View {
        switch key {
        case let .digit(value):
            Text("\(value)")
                .font(.app(size: 28, weight: .regular))
                .foregroundStyle(Color.PrimaryText)
                .frame(maxWidth: .infinity, minHeight: 50)
                .glassBackground(in: shape, tint: Color.glassTint)
        case .tripleZero:
            Text("000")
                .font(.app(size: 24, weight: .regular))
                .foregroundStyle(Color.PrimaryText)
                .frame(maxWidth: .infinity, minHeight: 50)
                .glassBackground(in: shape, tint: Color.glassTint)
        case .delete:
            Image("tag-cross")
                .resizable()
                .frame(width: 28, height: 28)
                .foregroundStyle(Color.PrimaryText)
                .frame(maxWidth: .infinity, minHeight: 50)
                .glassBackground(in: shape, tint: Color.glassTint)
        case let .op(op):
            Text(op.rawValue)
                .font(.app(size: 28, weight: .semibold))
                .foregroundStyle(Color.PrimaryText)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Color.lime.opacity(0.3), in: shape)
        case .clear:
            Text("C")
                .font(.app(size: 24, weight: .semibold))
                .foregroundStyle(Color.AlertRed)
                .frame(maxWidth: .infinity, minHeight: 50)
                .glassBackground(in: shape, tint: Color.glassTint)
        case .equals:
            Text("=")
                .font(.app(size: 30, weight: .semibold))
                .foregroundStyle(Color.onLime)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Color.lime, in: shape)
        case .done:
            Image(systemName: "checkmark")
                .font(.app(size: 24, weight: .semibold))
                .foregroundStyle(Color.LightIcon)
                .frame(maxWidth: .infinity, minHeight: 50)
                .glassBackground(in: shape, tint: Color.DarkBackground, fallback: Color.DarkBackground)
        }
    }

    private func press(_ key: Key) {
        switch key {
        case let .digit(value): expression.append(digit: value)
        case .tripleZero: expression.appendTripleZero()
        case .delete: expression.deleteBackward()
        case let .op(op): expression.append(op)
        case .clear: expression.clear()
        case .equals: expression.evaluate()
        case .done: onDone()
        }
    }

    private func accessibilityName(_ key: Key) -> String {
        switch key {
        case let .digit(value): "\(value)"
        case .tripleZero: "Ba số không"
        case .delete: "Xóa"
        case .op(.add): "Cộng"
        case .op(.subtract): "Trừ"
        case .op(.multiply): "Nhân"
        case .op(.divide): "Chia"
        case .clear: "Xóa hết"
        case .equals: "Bằng"
        case .done: "Xong"
        }
    }
}
