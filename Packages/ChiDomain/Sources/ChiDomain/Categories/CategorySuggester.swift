import Foundation

/// Category suggestions when paying a payee (docs/sd/04-business-logic.md, BR-CAT-02, 03, BR-DM-11).
public enum CategorySuggester {
    /// BR-CAT-02: chosen ahead on W03 only for a payee that remembers a category still shown (BR-DM-06).
    public static func preselected(payee: PayeeItem?, categories: [CategoryItem]) -> UUID? {
        guard let payee, payee.rememberCategory,
              let id = payee.defaultCategoryID,
              let category = categories.first(where: { $0.id == id }),
              CategoryRules.isVisible(category, in: categories)
        else { return nil }
        return id
    }

    /// C01's suggestion group from W03, without repeats and hidden categories: the payee's remembered category,
    /// the category of the latest payment to the payee (BR-CAT-03), then favourites in picker order (BR-DM-11).
    /// `ordered` is every category in picker order (top-level, each followed by its subcategories).
    public static func suggestions(payee: PayeeItem?, lastCategoryID: UUID?, ordered: [CategoryItem]) -> [CategoryItem] {
        var ids: [UUID] = []
        if let payee, payee.rememberCategory, let id = payee.defaultCategoryID {
            ids.append(id)
        }
        if let lastCategoryID {
            ids.append(lastCategoryID)
        }
        ids += ordered.filter(\.isFavorite).map(\.id)

        var seen = Set<UUID>()
        return ids.compactMap { id in
            guard seen.insert(id).inserted,
                  let category = ordered.first(where: { $0.id == id }),
                  CategoryRules.isVisible(category, in: ordered)
            else { return nil }
            return category
        }
    }

    /// The tiles on W03 and W05: the suggestions topped up with top-level categories in picker order. A selected
    /// category that is not among them takes the first tile.
    public static func quickPicks(suggestions: [CategoryItem], topLevel: [CategoryItem], selected: CategoryItem?, count: Int = 5) -> [CategoryItem] {
        var items = suggestions
        for category in topLevel where !items.contains(where: { $0.id == category.id }) {
            items.append(category)
        }
        if let selected, !items.prefix(count).contains(where: { $0.id == selected.id }) {
            items.removeAll { $0.id == selected.id }
            items.insert(selected, at: 0)
        }
        return Array(items.prefix(count))
    }
}
