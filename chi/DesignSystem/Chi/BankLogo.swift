import SwiftUI

/// A bank's bundled logo (Assets.xcassets/BankLogos/bank-CODE) on a white tile, so it reads in dark mode too.
/// Falls back to the first letters of the name when there is no logo.
struct BankLogo: View {
    let code: String
    var name: String = ""
    var width: CGFloat = 64

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.18, style: .continuous)
        Group {
            if UIImage(named: "bank-\(code)") != nil {
                Image("bank-\(code)")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(width * 0.06)
            } else {
                Text(String((name.isEmpty ? code : name).prefix(3)).uppercased())
                    .font(.system(size: width * 0.22, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.onLime)
            }
        }
        .frame(width: width, height: width * 0.42)
        .background(Color.white, in: shape)
        .overlay(shape.strokeBorder(Color.Outline, lineWidth: 1))
        .accessibilityHidden(true)
    }
}
