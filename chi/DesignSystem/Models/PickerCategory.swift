import Foundation

/// What the category components need to draw one category.
/// Dime bound these components to its Core Data `Category`; chi maps its own model to this value instead.
struct PickerCategory: Identifiable, Hashable {
    let id: UUID
    var name: String
    var emoji: String
    /// Hex string such as `#F2994A`, read with `Color(hex:)`.
    var colourHex: String
    var income: Bool = false

    init(id: UUID = UUID(), name: String, emoji: String, colourHex: String, income: Bool = false) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.colourHex = colourHex
        self.income = income
    }

    // Names kept from Dime's Core Data accessors so the copied views read unchanged.
    var wrappedName: String { name }
    var wrappedEmoji: String { emoji }
    var wrappedColour: String { colourHex }
}
