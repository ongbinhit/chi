import ChiData
import ChiDomain
import SwiftUI

/// W03 Xem trước chuyển khoản — docs/sd/02-screens.md. Fits one screen on current iPhones.
struct PaymentPreviewScreen: View {
    let payload: VietQRPayload

    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var amountEntry = AmountInput()
    @State private var savePayee = true
    @State private var categoryID: UUID?
    @State private var note = ""
    @State private var showsErrors = false
    @State private var hasLoaded = false
    @State private var isOpening = false
    @State private var openError: AppMessage?

    var body: some View {
        let payee = store.payee(bin: payload.bankBin, account: payload.accountNumber)
        let bank = store.bank(bin: payload.bankBin)

        ScrollView {
            VStack(spacing: 14) {
                recipientCard(bank: bank, payee: payee)
                AmountEntryCard(entry: amountEntry)
                CategoryQuickGrid(
                    selection: $categoryID,
                    payeeID: payee?.id,
                    pickerContext: .payment(payeeID: payee?.id),
                    isError: showsErrors && categoryID == nil
                )
                NoteCard(note: $note, amountEntry: amountEntry)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .safeAreaInset(edge: .bottom) {
            AmountEntryBottomBar(entry: amountEntry) {
                VStack(spacing: 8) {
                    // Shown here: toasts sit under the full-screen scanner.
                    if let openError {
                        Text(openError.text)
                            .font(.app(.footnote, weight: .medium))
                            .foregroundStyle(Color.AlertRed)
                            .multilineTextAlignment(.center)
                    }
                    Button("Tiếp tục") {
                        Task { await proceed() }
                    }
                    .buttonStyle(.chiPrimary)
                    .disabled(!isValid || isOpening)
                }
            }
        }
        .navigationTitle("Chuyển khoản")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.PrimaryBackground, for: .navigationBar)
        .onAppear { load(payee) }
    }

    /// Who is paid, in three lines next to the bank logo: account holder, account number (tap to copy) and the bank's
    /// full name. "Lưu" on the right is the "Lưu người nhận" switch (BR-CAT-04).
    private func recipientCard(bank: Bank?, payee: PayeeItem?) -> some View {
        // The holder's name is only known when a QR code carries it (tag 59); many codes print it beside the code
        // instead. Fall back to the name read from an earlier code of the same payee, and never guess.
        let holder = payload.recipientName ?? payee?.qrName
        return HStack(spacing: 12) {
            BankLogo(code: bank?.code ?? "", name: bank?.shortName ?? payload.bankBin, width: 48)
            Button {
                UIPasteboard.general.string = payload.accountNumber
                router.show(.accountCopied)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    if let holder {
                        Text(holder)
                            .font(.app(.headline))
                            .foregroundStyle(Color.PrimaryText)
                    } else {
                        Text("Mã QR không có tên chủ TK")
                            .font(.app(.subheadline, weight: .medium))
                            .foregroundStyle(Color.SubtitleText)
                    }
                    HStack(spacing: 4) {
                        Text("STK \(payload.accountNumber)")
                            .font(.app(.subheadline, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.PrimaryText)
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.SubtitleText)
                    }
                    Text(bank?.name ?? "Ngân hàng (BIN \(payload.bankBin))")
                        .font(.app(.footnote))
                        .foregroundStyle(Color.SubtitleText)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Sao chép số tài khoản")
            savePayeeToggle
        }
        .padding(12)
        .background(Color.SecondaryBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var savePayeeToggle: some View {
        Button {
            savePayee.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: savePayee ? "checkmark.circle.fill" : "circle")
                Text("Lưu")
            }
            .font(.app(.subheadline, weight: .semibold))
            .foregroundStyle(savePayee ? Color.onLime : Color.SubtitleText)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(savePayee ? Color.lime : Color.PrimaryBackground, in: Capsule())
        }
        .buttonStyle(BouncyButton(duration: 0.15, scale: 0.94))
        .accessibilityLabel("Lưu người nhận")
        .accessibilityValue(savePayee ? "Bật" : "Tắt")
        .accessibilityAddTraits(.isToggle)
    }

    /// BR-PAY-01.
    private var isValid: Bool {
        amountEntry.isValid && categoryID != nil
    }

    private func load(_ payee: PayeeItem?) {
        guard !hasLoaded else { return }
        hasLoaded = true
        amountEntry.load(payload.amount?.dong)
        // BR-CAT-02: only a remembered category that is still shown.
        categoryID = CategorySuggester.preselected(payee: payee, categories: store.categories)
        // BR-PAY-12: the QR code's own transfer content first; without one, a saved payee's last note.
        let lastNote = payee.flatMap { $0.rememberCategory ? store.lastNote(payeeID: $0.id) : nil }
        note = PaymentPrefill.note(qrContent: payload.transferContent, lastNote: lastNote)
    }

    /// BR-PAY-02..05, BR-PAY-11: straight to the bank app, with no screen or question in between (review 28/11/2026).
    /// The VietQR code carries recipient, amount and the note as transfer content. Opening the app records the
    /// expense; one that did not go through is deleted by the person, or sent again with "Chuyển lại" on W07.
    private func proceed() async {
        guard isValid, let categoryID, let amount = amountEntry.amount else {
            showsErrors = true
            return
        }
        isOpening = true
        defer { isOpening = false }
        openError = nil
        let content = TransferContent.make(from: note)
        let code = VietQREncoder.payload(bankBin: payload.bankBin, accountNumber: payload.accountNumber, amount: Money(amount), content: content)
        let outcome = await BankHandoff().open(store.paymentApps, payload: code)
        guard case let .opened(appID) = outcome else {
            openError = outcome.message
            return
        }
        // BR-PAY-05, then BR-BUD-03.
        let month = StatsPeriod.containing(.now, kind: .month).interval
        let before = store.total(in: month)
        do {
            try store.recordPayment(PaymentInput(payload: payload, amount: Money(amount), categoryID: categoryID, note: note,
                                                 transferContent: content, bankAppID: appID, savePayee: savePayee))
            router.show(AppMessage.afterRecording(before: before, after: before + Money(amount), budget: store.monthlyBudget))
        } catch {
            // Rare: the bank app is already open. The person sees MSG-E18 on returning (docs/pd/05-features.md, 5.4).
            router.show(error: error)
        }
        router.isScanning = false
    }
}
