import ChiDomain
import PhotosUI
import SwiftUI

/// W02 → W03 in one full-screen flow, opened by the tab bar's scan button.
struct PaymentFlowView: View {
    @Environment(AppData.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var path: [VietQRPayload] = []
    @State private var isAddingManually = false

    var body: some View {
        NavigationStack(path: $path) {
            ScannerScreen(
                onScan: { payload in path.append(payload) },
                onManualEntry: { isAddingManually = true }
            )
            .navigationDestination(for: VietQRPayload.self) { payload in
                PaymentPreviewScreen(payload: payload)
            }
        }
        // "Ghi tay": W05 over the scanner; saving closes the whole flow.
        .sheet(isPresented: $isAddingManually) {
            TransactionFormScreen(mode: .add) {
                router.isScanning = false
            }
        }
        // The camera screen is always dark; W03 and W05 follow the app's appearance.
        .preferredColorScheme(path.isEmpty && !isAddingManually ? .dark : store.appearance.colorScheme)
    }
}

/// W02 Quét QR — docs/sd/02-screens.md; docs/pd/05-features.md, 5.3.
struct ScannerScreen: View {
    let onScan: (VietQRPayload) -> Void
    let onManualEntry: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var camera = QRScannerController()
    @State private var permission = CameraPermission.status
    @State private var isTorchOn = false
    @State private var error: AppMessage?
    @State private var photo: PhotosPickerItem?
    @State private var pastedAccount: PastedAccount?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(white: 0.12), Color(white: 0.04)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if permission == .authorized {
                QRScannerView(controller: camera)
                    .ignoresSafeArea()
            }

            VStack(spacing: 0) {
                topBar
                Spacer()
                ViewfinderShape()
                    .stroke(Color.lime, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    .frame(width: 270, height: 270)
                VStack(spacing: 6) {
                    Text("Đưa mã QR vào khung")
                        .font(.app(.headline))
                    Text("Đọc được mã là chi. tự điền khoản chi")
                        .font(.app(.subheadline))
                        .opacity(0.75)
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.4), radius: 4)
                .padding(.top, 28)
                if permission == .denied {
                    deniedNotice
                } else if let error {
                    errorBanner(error)
                }
                Spacer()
                actions
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 20)
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            camera.onCode = { text in read(text) }
            if permission == .notDetermined {
                permission = await CameraPermission.request() ? .authorized : .denied
            }
            if permission == .authorized { camera.start() }
        }
        .onAppear {
            if permission == .authorized { camera.start() }
        }
        .onDisappear {
            // PD-4-05, PD-4-07: no camera or torch once W02 is gone.
            camera.stop()
            isTorchOn = false
        }
        .onChange(of: photo) { _, item in
            guard let item else { return }
            photo = nil
            Task { await readPhoto(item) }
        }
        .sheet(item: $pastedAccount) { pasted in
            BankPickerSheet(accountNumber: pasted.number) { bank in
                pastedAccount = nil
                scanned(VietQRPayload(bankBin: bank.bin, accountNumber: pasted.number))
            }
        }
    }

    private var topBar: some View {
        HStack {
            // Size and shape inside the label: outside it, only the word itself takes the tap.
            Button { dismiss() } label: {
                Text("Đóng")
                    .font(.app(.body, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(minWidth: 64, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            Spacer()
            if permission == .authorized, QRScannerController.deviceHasTorch {
                Button {
                    isTorchOn.toggle()
                    camera.setTorch(isTorchOn)
                } label: {
                    Image(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .accessibilityLabel("Đèn flash")
            }
        }
        .padding(.top, 8)
    }

    /// MSG-E01 with a way to Settings; the three buttons below still work.
    private var deniedNotice: some View {
        VStack(spacing: 10) {
            Text(AppMessage.cameraDenied.text)
                .font(.app(.subheadline, weight: .medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Button { CameraPermission.openSettings() } label: {
                Text("Mở Cài đặt")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(Color.onLime)
                    .padding(.horizontal, 16)
                    .frame(height: 36)
                    .background(Color.lime, in: Capsule())
            }
        }
        .padding(.top, 16)
    }

    private func errorBanner(_ message: AppMessage) -> some View {
        Text(message.text)
            .font(.app(.subheadline, weight: .medium))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.AlertRed.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 12)
            .padding(.top, 16)
            .transition(.opacity)
    }

    /// Chọn ảnh, Dán QR/STK, Ghi tay (W02 items 4, 7, 8).
    private var actions: some View {
        HStack(alignment: .top) {
            PhotosPicker(selection: $photo, matching: .images) {
                actionLabel("Chọn ảnh", systemImage: "photo")
            }
            .buttonStyle(BouncyButton(duration: 0.15, scale: 0.94))
            .frame(maxWidth: .infinity)

            // PD-4-08: the system paste button reads the clipboard without iOS asking for permission.
            VStack(spacing: 10) {
                PasteButton(payloadType: String.self) { strings in
                    let text = strings.first ?? ""
                    Task { @MainActor in readPasted(text) }
                }
                .labelStyle(.iconOnly)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .tint(Color.white.opacity(0.22))
                .frame(width: 60, height: 60)
                Text("Dán QR/STK")
                    .font(.app(.subheadline))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)

            Button(action: onManualEntry) {
                actionLabel("Ghi tay", systemImage: "pencil")
            }
            .buttonStyle(BouncyButton(duration: 0.15, scale: 0.94))
            .frame(maxWidth: .infinity)
        }
    }

    private func actionLabel(_ title: String, systemImage: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 22, weight: .semibold))
                .frame(width: 60, height: 60)
                .background(.ultraThinMaterial, in: Circle())
            Text(title)
                .font(.app(.subheadline))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(.white)
    }

    // MARK: Reading

    /// BR-QR-01..09 for a code from the camera. A code without the holder's name (tag 59) gets the name printed
    /// beside it, read from the current frame on the device (BR-QR-10).
    private func read(_ text: String) {
        let payload: VietQRPayload
        do {
            payload = try VietQRParser.parse(text)
        } catch {
            show(AppMessage(error))
            return
        }
        guard payload.recipientName == nil, let frame = camera.currentFrame() else {
            scanned(payload)
            return
        }
        camera.stop()
        Task {
            scanned(Self.withPrintedName(payload, lines: await Self.printedLines(in: frame)))
        }
    }

    /// W02 "Chọn ảnh": the first code that is a valid VietQR; otherwise the first code's error, or MSG-E06. The
    /// printed name comes from the same photo when the code has none (BR-QR-10).
    private func readPhoto(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self) else {
            show(.noQRInImage)
            return
        }
        let result = await QRImageReader.read(data)
        guard let first = result.codes.first else {
            show(.noQRInImage)
            return
        }
        guard let payload = result.codes.lazy.compactMap({ try? VietQRParser.parse($0) }).first else {
            do {
                _ = try VietQRParser.parse(first)
            } catch {
                show(AppMessage(error))
            }
            return
        }
        scanned(payload.recipientName == nil ? Self.withPrintedName(payload, lines: result.lines) : payload)
    }

    /// Reading the frame may take a moment; W03 must not wait more than this for a name (SD 1.6: W03 within a second
    /// of the code entering the frame, give or take).
    private static let nameReadingLimit: Duration = .milliseconds(1_200)

    private static func printedLines(in frame: CGImage) async -> [String] {
        await withTaskGroup(of: [String]?.self) { group in
            group.addTask { await QRImageReader.lines(in: frame) }
            group.addTask {
                try? await Task.sleep(for: nameReadingLimit)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first ?? []
        }
    }

    /// BR-QR-10: bank names on the card are never the holder's name.
    private static func withPrintedName(_ payload: VietQRPayload, lines: [String]) -> VietQRPayload {
        var named = payload
        let bankNames = BankDirectory.shared.banks.flatMap { [$0.shortName, $0.name] }
        named.recipientName = PrintedName.find(in: lines, ignoring: bankNames)
        return named
    }

    /// W02 "Dán QR/STK": a VietQR code opens W03, an account number opens C05, anything else is MSG-E02.
    private func readPasted(_ text: String) {
        switch PastedRecipient.parse(text) {
        case let .qr(payload): scanned(payload)
        case let .accountNumber(number): pastedAccount = PastedAccount(number: number)
        case nil: show(.notVietQR)
        }
    }

    private func scanned(_ payload: VietQRPayload) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        error = nil
        camera.stop()
        onScan(payload)
    }

    /// The error stays three seconds (W02 item 6).
    private func show(_ message: AppMessage) {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        withAnimation { error = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation {
                if error == message { error = nil }
            }
        }
    }
}

private struct PastedAccount: Identifiable {
    let number: String
    var id: String { number }
}

/// Four corner brackets of a QR viewfinder.
private struct ViewfinderShape: Shape {
    func path(in rect: CGRect) -> Path {
        let length = rect.width * 0.18
        let radius: CGFloat = 24
        var path = Path()
        for corner in 0 ..< 4 {
            let flipX = corner == 1 || corner == 2
            let flipY = corner >= 2
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: flipX ? rect.maxX - x : rect.minX + x, y: flipY ? rect.maxY - y : rect.minY + y)
            }
            path.move(to: point(0, length))
            path.addLine(to: point(0, radius))
            path.addQuadCurve(to: point(radius, 0), control: point(0, 0))
            path.addLine(to: point(length, 0))
        }
        return path
    }
}
