import ChiData
import ChiDomain
import SwiftUI

/// W09-12 Xóa danh mục — docs/sd/02-screens.md. Shown when something still uses the category (BR-DM-08).
struct CategoryDeleteSheet: View {
    let category: CategoryItem

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var choice = Choice.move
    @State private var targetID: UUID?

    private enum Choice {
        case move
        case hide
    }

    var body: some View {
        let transactions = store.transactionCount(category: category.id)
        let recurring = store.recurringCount(category: category.id)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        CategoryIcon(iconKey: category.iconKey, colorKey: category.colorKey, size: 48)
                        Text(summary(transactions: transactions, recurring: recurring))
                            .font(.app(.body, weight: .medium))
                            .foregroundStyle(Color.PrimaryText)
                    }

                    option(.move, title: "Chuyển sang danh mục khác", detail: "Chuyển toàn bộ giao dịch và chi phí định kỳ rồi xóa danh mục.")
                    if choice == .move {
                        Card {
                            CategoryField(selection: $targetID, context: .target(excluded: [category.id], topLevelOnly: false), placeholder: "Chọn danh mục đích")
                        }
                    }
                    option(.hide, title: "Ẩn danh mục, giữ nguyên lịch sử", detail: "Danh mục không hiện khi tạo giao dịch mới nhưng vẫn có trong lịch sử và thống kê.")
                }
                .padding(20)
            }
            .screenBackground()
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    Button(action: confirm) {
                        Text(choice == .move ? "Chuyển và xóa" : "Ẩn danh mục")
                            .font(.app(.body, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(Color.AlertRed, in: Capsule())
                    }
                    .opacity(choice == .move && targetID == nil ? 0.4 : 1)
                    .disabled(choice == .move && targetID == nil)
                    Button { dismiss() } label: {
                        Text("Hủy")
                            .font(.app(.body, weight: .semibold))
                            .foregroundStyle(Color.SubtitleText)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .background(Color.PrimaryBackground)
            }
            .navigationTitle("Xóa danh mục")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.large])
    }

    private func summary(transactions: Int, recurring: Int) -> String {
        var text = "“\(category.name)” đang có \(transactions) giao dịch"
        if recurring > 0 {
            text += " và \(recurring) chi phí định kỳ"
        }
        return text + "."
    }

    private func option(_ value: Choice, title: String, detail: String) -> some View {
        Button {
            withAnimation { choice = value }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: choice == value ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(choice == value ? Color.PrimaryText : Color.SubtitleText)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.app(.body, weight: .semibold))
                        .foregroundStyle(Color.PrimaryText)
                    Text(detail)
                        .font(.app(.footnote))
                        .foregroundStyle(Color.SubtitleText)
                }
                Spacer()
            }
            .padding(16)
            .background(Color.SecondaryBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    /// BR-DM-08: move everything then delete in one write, or hide instead.
    private func confirm() {
        do {
            switch choice {
            case .move:
                guard let targetID else { return }
                try store.deleteCategory(category.id, movingTo: targetID)
            case .hide:
                try store.setHidden(category.id, true)
            }
            dismiss()
        } catch {
            router.show(error: error)
        }
    }
}

/// W09-13 Gộp danh mục — docs/sd/02-screens.md.
struct CategoryMergeSheet: View {
    let source: CategoryItem

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var targetID: UUID?
    @State private var isConfirming = false

    var body: some View {
        let hasChildren = store.hasChildren(source.id)
        let target = store.category(targetID)
        let transactions = store.transactionCount(category: source.id)
        let children = store.categories(parent: source.id, includeHidden: true).count

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Danh mục nguồn")
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.SubtitleText)
                    Card {
                        HStack(spacing: 12) {
                            CategoryIcon(iconKey: source.iconKey, colorKey: source.colorKey, size: 34)
                            Text(source.name)
                                .font(.app(.body, weight: .semibold))
                        }
                    }

                    Text("Gộp vào")
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.SubtitleText)
                    Card {
                        // BR-DM-10: a source with subcategories can only merge into a top-level category.
                        CategoryField(selection: $targetID, context: .target(excluded: [source.id], topLevelOnly: hasChildren), placeholder: "Chọn danh mục đích")
                    }

                    if let target {
                        Text("\(transactions) giao dịch\(children > 0 ? " và \(children) danh mục con" : "") sẽ chuyển sang “\(target.name)”. “\(source.name)” sẽ bị xóa.")
                            .font(.app(.footnote))
                            .foregroundStyle(Color.SubtitleText)
                    }
                }
                .padding(20)
            }
            .screenBackground()
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    Button { isConfirming = true } label: {
                        Text("Gộp")
                            .font(.app(.body, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(Color.AlertRed, in: Capsule())
                    }
                    .opacity(target == nil ? 0.4 : 1)
                    .disabled(target == nil)
                    Button { dismiss() } label: {
                        Text("Hủy")
                            .font(.app(.body, weight: .semibold))
                            .foregroundStyle(Color.SubtitleText)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .background(Color.PrimaryBackground)
            }
            .navigationTitle("Gộp danh mục")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationSheet(
                isPresented: $isConfirming,
                title: LocalizedStringKey(AppConfirmation.mergeCategory(source: "", target: "", count: 0).title),
                message: LocalizedStringKey(AppConfirmation.mergeCategory(source: source.name, target: target?.name ?? "", count: transactions).message),
                destructiveTitle: "Gộp"
            ) {
                guard let target else { return }
                // BR-DM-10 in one write.
                do {
                    try store.merge(source.id, into: target.id)
                    router.show(.merged(into: target.name))
                    dismiss()
                } catch {
                    router.show(error: error)
                }
            }
        }
        .presentationDetents([.large])
    }
}
