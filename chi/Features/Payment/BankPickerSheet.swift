import ChiDomain
import SwiftUI

/// C05 Chọn ngân hàng — docs/sd/02-screens.md. Opens when "Dán QR/STK" on W02 found only an account number.
struct BankPickerSheet: View {
    let accountNumber: String
    let onPick: (Bank) -> Void

    @Environment(AppData.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(banks, id: \.bin) { bank in
                        Button {
                            onPick(bank)
                        } label: {
                            HStack(spacing: 12) {
                                BankLogo(code: bank.code, name: bank.shortName, width: 48)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(bank.shortName)
                                        .font(.app(.body, weight: .semibold))
                                        .foregroundStyle(Color.PrimaryText)
                                    Text(bank.name)
                                        .font(.app(.caption))
                                        .foregroundStyle(Color.SubtitleText)
                                        .lineLimit(1)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.SecondaryBackground)
                    }
                } header: {
                    Text("STK \(accountNumber)")
                        .font(.app(.subheadline, weight: .semibold))
                        .textCase(nil)
                }
            }
            .chiListStyle()
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Tìm ngân hàng")
            .navigationTitle("Chọn ngân hàng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    /// The bank of W09-01 first; search ignores accents (BR-TXN-06).
    private var banks: [Bank] {
        let preferred = store.defaultBank
        let ordered = (preferred.map { [$0] } ?? []) + store.banks.filter { $0.bin != preferred?.bin }
        let words = SearchText.words(search)
        guard !words.isEmpty else { return ordered }
        return ordered.filter { SearchText.matches(words: words, in: SearchText.haystack([$0.shortName, $0.name, $0.code])) }
    }
}
