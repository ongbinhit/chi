import ChiData
import ChiDomain
import SwiftUI
import UniformTypeIdentifiers

/// W09-08 Sao lưu và khôi phục — docs/sd/02-screens.md; docs/pd/05-features.md, 5.12.
struct BackupScreen: View {
    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var isWarning = false
    @State private var isImporting = false
    @State private var pendingRestore: BackupFile?
    @State private var shared: SharedFile?

    var body: some View {
        List {
            Section {
                Button {
                    isWarning = true
                } label: {
                    Label("Tạo bản sao lưu", systemImage: "square.and.arrow.up")
                        .font(.app(.body, weight: .medium))
                }
            } footer: {
                Text("Lưu toàn bộ danh mục, người nhận, giao dịch, chi phí định kỳ và cài đặt vào một tệp. Bạn chọn nơi lưu.")
            }
            .listRowBackground(Color.SecondaryBackground)

            Section {
                Button {
                    isImporting = true
                } label: {
                    Label("Khôi phục từ tệp", systemImage: "square.and.arrow.down")
                        .font(.app(.body, weight: .medium))
                }
            } footer: {
                Text("Khôi phục sẽ thay toàn bộ dữ liệu hiện tại.")
            }
            .listRowBackground(Color.SecondaryBackground)
        }
        .chiListStyle()
        .navigationTitle("Sao lưu và khôi phục")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationSheet(
            isPresented: $isWarning,
            title: LocalizedStringKey(AppConfirmation.backupWarning.title),
            message: LocalizedStringKey(AppConfirmation.backupWarning.message),
            destructiveTitle: LocalizedStringKey(AppConfirmation.backupWarning.actionTitle)
        ) {
            makeBackup()
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            if case let .success(url) = result {
                read(url)
            }
        }
        .confirmationSheet(
            isPresented: Binding(get: { pendingRestore != nil }, set: { if !$0 { pendingRestore = nil } }),
            title: LocalizedStringKey(AppConfirmation.restoreBackup(createdAt: "").title),
            message: LocalizedStringKey(AppConfirmation.restoreBackup(createdAt: DisplayFormat.dateTime(pendingRestore?.createdAt ?? .now)).message),
            destructiveTitle: LocalizedStringKey(AppConfirmation.restoreBackup(createdAt: "").actionTitle)
        ) {
            restore()
        }
        .sheet(item: $shared) { file in
            ActivityView(items: [file.url])
                .presentationDetents([.medium, .large])
        }
    }

    /// BR-BAK-01..03, after MSG-C05.
    private func makeBackup() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        do {
            shared = SharedFile(url: try store.stack.backup.makeBackup(appVersion: version))
        } catch {
            router.show(.saveFailed)
        }
    }

    /// BR-BAK-04, reading: MSG-E12 or MSG-E13, otherwise MSG-C04 with the backup's date.
    private func read(_ url: URL) {
        do {
            pendingRestore = try store.stack.backup.read(url)
        } catch {
            router.show(AppMessage(error))
        }
    }

    /// BR-BAK-04, writing: everything in one save, the old data kept on failure.
    private func restore() {
        guard let file = pendingRestore else { return }
        do {
            try store.stack.backup.restore(file)
            router.show(.restored)
        } catch {
            router.show(error: error)
        }
    }
}

/// W09-09 Xuất dữ liệu — docs/sd/02-screens.md.
struct ExportScreen: View {
    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var period: TransactionFilter.Period = .thisMonth
    @State private var isCustom = false
    @State private var from = Calendar.chi.date(byAdding: .month, value: -1, to: .now) ?? .now
    @State private var to = Date.now
    @State private var shared: SharedFile?

    var body: some View {
        List {
            Section("Khoảng thời gian") {
                Picker("Khoảng thời gian", selection: $isCustom) {
                    Text("Có sẵn").tag(false)
                    Text("Tùy chọn").tag(true)
                }
                .pickerStyle(.segmented)
                if isCustom {
                    DatePicker("Từ ngày", selection: $from, in: ...Date.now, displayedComponents: .date)
                    DatePicker("Đến ngày", selection: $to, in: from ... Date.now, displayedComponents: .date)
                } else {
                    Picker("Kỳ", selection: $period) {
                        ForEach(TransactionFilter.Period.presets, id: \.self) { option in
                            Text(option.title()).tag(option)
                        }
                    }
                }
            }
            .listRowBackground(Color.SecondaryBackground)

            Section {
                Button("Xuất CSV", action: export)
                .buttonStyle(.chiPrimary)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
        .chiListStyle()
        .navigationTitle("Xuất dữ liệu")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shared) { file in
            ActivityView(items: [file.url])
                .presentationDetents([.medium, .large])
        }
    }

    /// BR-EXP-01..05 for the chosen period. "Tất cả" starts at the oldest transaction.
    private func export() {
        let now = Date.now
        let interval: DateInterval
        if isCustom {
            interval = StatsPeriod.custom(from: from, to: to).interval
        } else if let preset = period.interval(now: now) {
            interval = preset
        } else {
            let oldest = store.stack.transactions.items(in: nil).last?.occurredAt ?? now
            interval = StatsPeriod.custom(from: oldest, to: now).interval
        }
        do {
            shared = SharedFile(url: try store.stack.exporter.export(interval: interval) { store.bank(bin: $0) })
        } catch {
            router.show(.saveFailed)
        }
    }
}
