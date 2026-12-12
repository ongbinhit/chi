import ChiDomain
import SwiftUI

/// W09 Cài đặt — docs/sd/02-screens.md.
struct SettingsScreen: View {
    @Environment(AppData.self) private var store

    var body: some View {
        List {
            Section("Thanh toán") {
                row(.bankApp, "Ngân hàng", icon: "building.columns", color: "101", value: store.defaultBank?.shortName ?? "Chưa chọn")
            }
            Section("Chi tiêu") {
                row(.monthlyBudget, "Ngân sách tháng", icon: "chart.pie", color: "104", value: store.monthlyBudget?.formatted ?? "Chưa đặt")
                row(.categories, "Danh mục", icon: "square.grid.2x2", color: "106")
                row(.recurring, "Chi phí định kỳ", icon: "arrow.triangle.2.circlepath", color: "108")
            }
            Section("Bảo mật và dữ liệu") {
                row(.security, "Bảo mật", icon: "faceid", color: "110", value: store.appLockEnabled ? "Bật" : "Tắt")
                row(.backup, "Sao lưu và khôi phục", icon: "externaldrive", color: "112")
                row(.export, "Xuất dữ liệu", icon: "square.and.arrow.up", color: "114")
            }
            Section("Khác") {
                row(.appearance, "Giao diện", icon: "circle.lefthalf.filled", color: "122", value: store.appearance.title)
                row(.about, "Thông tin ứng dụng", icon: "info.circle", color: "124")
            }
        }
        .chiListStyle()
        .tabBarSpace()
        .navigationTitle("Cài đặt")
    }

    private func row(_ route: AppRoute, _ title: String, icon: String, color: String, value: String? = nil) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Color(color), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title)
                    .font(.app(.body))
                    .foregroundStyle(Color.PrimaryText)
                Spacer()
                if let value {
                    Text(value)
                        .font(.app(.body))
                        .foregroundStyle(Color.SubtitleText)
                }
            }
        }
        .listRowBackground(Color.SecondaryBackground)
    }
}

/// W09-02 Ngân sách tháng.
struct MonthlyBudgetScreen: View {
    @Environment(AppData.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var amount: Int64?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card(spacing: 10) {
                    Text("Hạn mức chi tiêu mỗi tháng")
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.SubtitleText)
                    AmountTextField(amount: $amount)
                    Text("chi. nhắc bạn khi chạm 80% và khi vượt hạn mức.")
                        .font(.app(.footnote))
                        .foregroundStyle(Color.SubtitleText)
                }

                Button("Lưu") {
                    store.monthlyBudget = amount.map(Money.init)
                    dismiss()
                }
                .buttonStyle(.chiPrimary)
                .disabled((amount ?? 0) <= 0)

                if store.monthlyBudget != nil {
                    Button("Bỏ ngân sách") {
                        store.monthlyBudget = nil
                        dismiss()
                    }
                    .font(.app(.body, weight: .semibold))
                    .foregroundStyle(Color.AlertRed)
                }
            }
            .padding(16)
        }
        .screenBackground()
        .navigationTitle("Ngân sách tháng")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            amount = store.monthlyBudget?.dong
        }
    }
}

/// W09-10 Giao diện.
struct AppearanceScreen: View {
    @Environment(AppData.self) private var store

    var body: some View {
        List {
            Section {
                ForEach(Appearance.allCases, id: \.self) { option in
                    Button {
                        store.appearance = option
                    } label: {
                        HStack {
                            Text(option.title)
                                .font(.app(.body))
                                .foregroundStyle(Color.PrimaryText)
                            Spacer()
                            if store.appearance == option {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.PrimaryText)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.SecondaryBackground)
                }
            }
        }
        .chiListStyle()
        .navigationTitle("Giao diện")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// W09-11 Thông tin ứng dụng.
struct AboutScreen: View {
    private let promises = ["Lưu trữ dữ liệu trên thiết bị", "Không lưu thông tin đăng nhập ngân hàng", "Không quảng cáo"]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                privacyCard
                footer
            }
            .padding(16)
        }
        .screenBackground()
        .navigationTitle("Thông tin ứng dụng")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "Phiên bản \(short) · Build \(build)"
    }

    private var header: some View {
        VStack(spacing: 6) {
            ChiWordmark(size: 56)
            Text("Cash History & Insights")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(Color.SubtitleText)
            Text("Scan. Pay. Track.")
                .font(.app(.footnote))
                .foregroundStyle(Color.SubtitleText)
            Text(version)
                .font(.app(.footnote))
                .foregroundStyle(Color.SubtitleText)
            Text("Hiểu rõ từng khoản chi, quản lý tài chính theo cách của bạn.")
                .font(.app(.body))
                .foregroundStyle(Color.SubtitleText)
                .multilineTextAlignment(.center)
                .padding(.top, 10)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private var privacyCard: some View {
        Card(spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "checkmark.shield")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.limeIcon)
                    .frame(width: 48, height: 48)
                    .background(Color.lime.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Riêng tư ngay từ thiết kế")
                        .font(.app(.headline))
                        .foregroundStyle(Color.PrimaryText)
                    Text("Dữ liệu tài chính thuộc về bạn.")
                        .font(.app(.subheadline))
                        .foregroundStyle(Color.SubtitleText)
                }
            }
            Divider()
            ForEach(promises, id: \.self) { promise in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.limeIcon)
                        .accessibilityHidden(true)
                    Text(promise)
                        .font(.app(.callout))
                        .foregroundStyle(Color.PrimaryText)
                }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Text("Made with")
                Image(systemName: "heart")
                    .foregroundStyle(Color.limeIcon)
                    .accessibilityLabel("love")
                Text("in Vietnam")
            }
            .font(.app(.footnote))
            Text("© 2026 chi. All rights reserved.")
                .font(.app(.subheadline))
        }
        .foregroundStyle(Color.SubtitleText)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}
