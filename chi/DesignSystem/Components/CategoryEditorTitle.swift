// Copied from Dime: Views/CategoryView.swift (CategoryEditorTitle only).

import SwiftUI

struct CategoryEditorTitle: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.app(.title3, weight: .semibold))
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundColor(Color.PrimaryText)
    }
}
