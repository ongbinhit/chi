import ChiDomain
import Testing

struct AmountExpressionTests {
    private func typed(_ keys: String) -> AmountExpression {
        var expression = AmountExpression()
        for key in keys {
            switch key {
            case "+": expression.append(.add)
            case "-": expression.append(.subtract)
            case "*": expression.append(.multiply)
            case "/": expression.append(.divide)
            case "<": expression.deleteBackward()
            default: expression.append(digit: Int(String(key)) ?? 0)
            }
        }
        return expression
    }

    @Test("Nhân chia trước, cộng trừ sau")
    func precedence() {
        #expect(typed("10000+5000*2").result == 20_000)
        #expect(typed("100000-20000/4").result == 95_000)
        #expect(typed("10000+5000*2").display == "10.000 + 5.000 × 2")
    }

    @Test("Chia làm tròn đến đồng, chia cho 0 không có kết quả")
    func division() {
        #expect(typed("10000/3").result == 3_333)
        #expect(typed("20000/3").result == 6_667)
        #expect(typed("5/0").result == nil)
    }

    @Test("Phép tính gõ liền nhau thì thay phép trước, phép tính ở cuối bị bỏ qua")
    func operators() {
        #expect(typed("5000+*2").display == "5.000 × 2")
        #expect(typed("5000+").result == 5_000)
        #expect(typed("+5").display == "5")
    }

    @Test("Xóa lùi từng chữ số rồi đến phép tính")
    func deleteBackward() {
        #expect(typed("123<").display == "12")
        #expect(typed("12+3<<").display == "12")
    }

    @Test("= thay biểu thức bằng kết quả, kết quả âm thì giữ nguyên")
    func evaluate() {
        var expression = typed("55000+20000")
        expression.evaluate()
        #expect(expression.display == "75.000")
        var negative = typed("5000-9000")
        negative.evaluate()
        #expect(negative.display == "5.000 − 9.000")
        #expect(negative.result == -4_000)
    }

    @Test("Mỗi số tối đa 13 chữ số, 000 thêm ba số 0")
    func limits() {
        #expect(typed("12345678901234567").display == Money(1_234_567_890_123).formattedNumber)
        var expression = typed("55")
        expression.appendTripleZero()
        #expect(expression.result == 55_000)
    }
}
