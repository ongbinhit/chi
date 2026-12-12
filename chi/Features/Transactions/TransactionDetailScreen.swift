import ChiData
import ChiDomain
import SwiftUI

/// W07 Chi tiết giao dịch — docs/sd/02-screens.md.
struct TransactionDetailScreen: View {
    let transactionID: UUID

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false
    @State private var isDeleting = false
    @State private var isPickingCategory = false
    @State private var isRetrying = false

    var body: some View {
        Group {
            if let display = store.transaction(transactionID) {
                content(display)
            } else {
                EmptyStateView(systemImage: "tray", title: "Giao dịch không còn tồn tại")
            }
        }
        .screenBackground()
        .navigationTitle("Chi tiết")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ display: TransactionDisplay) -> some View {
        let item = display.item
        return ScrollView {
            VStack(spacing: 16) {
                header(display)

                Card(spacing: 14) {
                    InfoRow("Thời gian", value: DisplayFormat.dateTime(item.occurredAt))
                    if let payee = display.payee {
                        Divider()
                        InfoRow("Người nhận", value: DisplayFormat.payeeName(payee, bank: display.bank))
                        InfoRow("Ngân hàng", value: display.bank?.shortName ?? "BIN \(payee.bankBin)") {
                            if let bank = display.bank {
                                BankLogo(code: bank.code, name: bank.shortName, width: 44)
                            }
                        }
                        InfoRow("Số tài khoản", value: payee.accountNumber) {
                            Button {
                                UIPasteboard.general.string = payee.accountNumber
                                router.show(.accountCopied)
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color.SubtitleText)
                            }
                            .accessibilityLabel("Sao chép số tài khoản")
                        }
                        if let content = item.transferContent, !content.isEmpty {
                            // BR-PAY-11: the transfer content sent to the bank, made from the note.
                            InfoRow("Nội dung CK", value: content)
                        }
                    }
                    Divider()
                    Button {
                        isPickingCategory = true
                    } label: {
                        HStack(spacing: 10) {
                            Text("Danh mục")
                                .font(.app(.subheadline))
                                .foregroundStyle(Color.SubtitleText)
                            Spacer(minLength: 12)
                            CategoryIcon(iconKey: display.category.iconKey, colorKey: display.category.colorKey, size: 28)
                            Text(display.categoryPath)
                                .font(.app(.body, weight: .medium))
                                .foregroundStyle(Color.PrimaryText)
                                .multilineTextAlignment(.trailing)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.SubtitleText)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    // A one-line note on a manual expense is already the title (BR-FMT-04).
                    if let note = item.note, !note.isEmpty, note != display.title {
                        InfoRow("Ghi chú", value: note)
                    }
                }

                if display.item.source == .qr, display.payee != nil {
                    // BR-PAY-08: send the same transfer again when the first one did not go through.
                    Button("Chuyển lại") {
                        Task { await retry(display) }
                    }
                    .buttonStyle(.chiPrimary)
                    .disabled(isRetrying)
                }

                Button(role: .destructive) {
                    isDeleting = true
                } label: {
                    Text("Xóa bản ghi")
                        .font(.app(.body, weight: .semibold))
                        .foregroundStyle(Color.AlertRed)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color.AlertRed.opacity(0.1), in: Capsule())
                }
            }
            .padding(16)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Sửa") { isEditing = true }
            }
        }
        .sheet(isPresented: $isEditing) {
            TransactionFormScreen(mode: .edit(transactionID))
        }
        .sheet(isPresented: $isPickingCategory) {
            CategoryPicker(selection: categoryBinding(item))
        }
        .confirmationSheet(
            isPresented: $isDeleting,
            title: LocalizedStringKey(AppConfirmation.deleteRecord.title),
            message: LocalizedStringKey(AppConfirmation.deleteRecord.message),
            destructiveTitle: LocalizedStringKey(AppConfirmation.deleteRecord.actionTitle)
        ) {
            // BR-TXN-04.
            do {
                try store.deleteTransaction(transactionID)
                dismiss()
            } catch {
                router.show(error: error)
            }
        }
    }

    private func header(_ display: TransactionDisplay) -> some View {
        VStack(spacing: 10) {
            CategoryIcon(iconKey: display.category.iconKey, colorKey: display.category.colorKey, size: 64)
            Text(display.title)
                .font(.app(.title3, weight: .semibold))
                .foregroundStyle(Color.PrimaryText)
                .multilineTextAlignment(.center)
            MoneyText(money: display.item.amount, font: .app(size: 40, weight: .bold))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    /// BR-PAY-08: straight to the bank app again with the same recipient, amount and transfer content. The expense is
    /// already recorded, so nothing new is saved.
    private func retry(_ display: TransactionDisplay) async {
        guard let payee = display.payee else { return }
        isRetrying = true
        defer { isRetrying = false }
        let item = display.item
        let code = VietQREncoder.payload(bankBin: payee.bankBin, accountNumber: payee.accountNumber, amount: item.amount, content: item.transferContent)
        let outcome = await BankHandoff().open(store.paymentApps, payload: code)
        if let message = outcome.message {
            router.show(message)
        }
    }

    private func categoryBinding(_ item: TransactionItem) -> Binding<UUID?> {
        Binding(
            get: { item.categoryID },
            set: { newValue in
                guard let newValue, let current = store.transaction(transactionID)?.item, newValue != current.categoryID else { return }
                // BR-CAT-05: the repository also updates the payee's remembered category.
                do {
                    try store.update(transactionID, with: TransactionEdit(amount: current.amount, occurredAt: current.occurredAt,
                                                                          categoryID: newValue, note: current.note))
                } catch {
                    router.show(error: error)
                }
            }
        )
    }
}
