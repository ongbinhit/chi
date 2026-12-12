import ChiDomain
import SwiftUI

/// W09-01 Ngân hàng — docs/sd/02-screens.md. The bank apps chi. can open (PaymentApps): Vietcombank and MoMo.
/// The full bank list stays in Resources/banks.json for naming the recipient's bank on W03 and W07.
struct BankAppScreen: View {
    @Environment(AppData.self) private var store

    var body: some View {
        List {
            Section {
                ForEach(PaymentApps.all) { app in
                    Button {
                        if let bank = bank(for: app) {
                            store.defaultBankBin = bank.bin
                        }
                    } label: {
                        row(app)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.SecondaryBackground)
                }
            }
        }
        .chiListStyle()
        .navigationTitle("Ngân hàng")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ app: PaymentApp) -> some View {
        let bank = bank(for: app)
        return HStack(spacing: 12) {
            BankLogo(code: app.id, name: app.name, width: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.app(.body, weight: .semibold))
                    .foregroundStyle(Color.PrimaryText)
                if let bank {
                    Text(bank.name)
                        .font(.app(.caption))
                        .foregroundStyle(Color.SubtitleText)
                        .lineLimit(2)
                }
                if !BankLauncher.isInstalled(app) {
                    Text("Chưa cài trên máy")
                        .font(.app(.caption, weight: .medium))
                        .foregroundStyle(Color.warning)
                }
            }
            Spacer(minLength: 8)
            if bank?.bin == store.defaultBankBin {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.lime)
                    .accessibilityLabel("Đang chọn")
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func bank(for app: PaymentApp) -> Bank? {
        store.banks.first { $0.code == app.id }
    }
}
