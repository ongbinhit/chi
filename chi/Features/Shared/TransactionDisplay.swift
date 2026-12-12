import ChiDomain
import SwiftUI

/// A transaction with everything a row or detail screen shows, already resolved by the data source.
struct TransactionDisplay: Identifiable, Hashable {
    let item: TransactionItem
    /// BR-FMT-04.
    let title: String
    let category: CategoryItem
    /// Set when `category` is a subcategory, for `Ăn uống › Ăn sáng` (BR-FMT-06).
    let parentCategory: CategoryItem?
    let payee: PayeeItem?
    let bank: Bank?

    var id: UUID { item.id }

    /// BR-FMT-06.
    var categoryPath: String {
        if let parentCategory {
            return "\(parentCategory.name) › \(category.name)"
        }
        return category.name
    }
}

/// An amount as lists and the detail screen show it (docs/sd/02-screens.md, 2.3).
struct MoneyText: View {
    let money: Money
    var font: Font = .app(.body, weight: .semibold)

    var body: some View {
        Text(money.formatted)
            .font(font)
            .monospacedDigit()
            .foregroundStyle(Color.PrimaryText)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

/// One transaction in a list: W01 recent list, W06.
struct TransactionRow: View {
    let display: TransactionDisplay

    var body: some View {
        HStack(spacing: 12) {
            CategoryIcon(iconKey: display.category.iconKey, colorKey: display.category.colorKey)

            VStack(alignment: .leading, spacing: 3) {
                Text(display.title)
                    .font(.app(.body, weight: .semibold))
                    .foregroundStyle(Color.PrimaryText)
                    .lineLimit(1)
                Text("\(display.category.name) · \(DisplayFormat.time(display.item.occurredAt))")
                    .font(.app(.subheadline))
                    .foregroundStyle(Color.SubtitleText)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            MoneyText(money: display.item.amount)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
