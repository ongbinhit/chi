// Copied from Dime: Data/Helper.swift (Uncategorised only).

import Foundation

/// How a transaction without a category is shown.
enum Uncategorised {
    static let colour = "#8E8E93"
    static var name: String { String(localized: "No Category") }

    static func symbol(income: Bool) -> String {
        income ? "arrow.down.left" : "arrow.up.right"
    }
}
