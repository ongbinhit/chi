import AVFoundation
import CoreImage
import UIKit

/// Camera permission for W02 (docs/pd/04-platform.md, 4.2).
enum CameraPermission {
    enum Status {
        case notDetermined
        case authorized
        /// Denied or restricted: MSG-E01 with a way to Settings.
        case denied
    }

    static var status: Status {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: .authorized
        case .notDetermined: .notDetermined
        default: .denied
        }
    }

    static func request() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    @MainActor
    static func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

/// The camera session behind W02. Hands over raw QR strings; reading VietQR is the screen's job (docs/pd/04-platform.md,
/// 4.2). Session work runs on its own queue (PD-4-05).
final class QRScannerController: NSObject, AVCaptureMetadataOutputObjectsDelegate, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    /// PD-4-06: the same code is reported at most once in this many seconds.
    static let repeatInterval: TimeInterval = 2

    let session = AVCaptureSession()
    @MainActor var onCode: ((String) -> Void)?

    private let queue = DispatchQueue(label: "download.homelabx.chi.camera")
    private let output = AVCaptureMetadataOutput()
    /// Keeps the latest frame, so the printed name beside a code can be read when the code has none (BR-QR-10).
    private let frames = AVCaptureVideoDataOutput()
    private let frameLock = NSLock()
    private var latestFrame: CVPixelBuffer?
    private let imageContext = CIContext()
    private var device: AVCaptureDevice?
    private var isConfigured = false
    @MainActor private var lastCode: (text: String, at: Date)?

    /// PD-4-07: hide the torch button on devices without one.
    static var deviceHasTorch: Bool {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)?.hasTorch ?? false
    }

    func start() {
        queue.async {
            self.configureIfNeeded()
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    func stop() {
        queue.async {
            self.applyTorch(false)
            if self.session.isRunning { self.session.stopRunning() }
            self.frameLock.lock()
            self.latestFrame = nil
            self.frameLock.unlock()
        }
    }

    func setTorch(_ on: Bool) {
        queue.async { self.applyTorch(on) }
    }

    /// The most recent camera frame as an image, upright for a phone held in portrait.
    func currentFrame() -> CGImage? {
        frameLock.lock()
        let buffer = latestFrame
        frameLock.unlock()
        guard let buffer else { return nil }
        let image = CIImage(cvPixelBuffer: buffer).oriented(.right)
        return imageContext.createCGImage(image, from: image.extent)
    }

    /// Reads only codes inside `rect` of the preview, so a second code beside the frame is ignored.
    @MainActor
    func setRegionOfInterest(_ rect: CGRect, in layer: AVCaptureVideoPreviewLayer) {
        let converted = layer.metadataOutputRectConverted(fromLayerRect: rect)
        guard converted.width > 0, converted.height > 0 else { return }
        queue.async { self.output.rectOfInterest = converted }
    }

    // MARK: AVCaptureMetadataOutputObjectsDelegate (called on the main queue)

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let text = (metadataObjects.first as? AVMetadataMachineReadableCodeObject)?.stringValue else { return }
        MainActor.assumeIsolated { deliver(text) }
    }

    // MARK: AVCaptureVideoDataOutputSampleBufferDelegate (called on the camera queue)

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        frameLock.lock()
        latestFrame = buffer
        frameLock.unlock()
    }

    // MARK: Private

    @MainActor
    private func deliver(_ text: String) {
        let now = Date()
        if let lastCode, lastCode.text == text, now.timeIntervalSince(lastCode.at) < Self.repeatInterval { return }
        lastCode = (text, now)
        onCode?(text)
    }

    /// PD-4-04: back wide camera, QR only, close focus where supported.
    private func configureIfNeeded() {
        guard !isConfigured else { return }
        isConfigured = true
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .high
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input), session.canAddOutput(output)
        else { return }
        session.addInput(input)
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.qr]
        if session.canAddOutput(frames) {
            frames.alwaysDiscardsLateVideoFrames = true
            frames.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            frames.setSampleBufferDelegate(self, queue: queue)
            session.addOutput(frames)
        }
        if camera.isAutoFocusRangeRestrictionSupported, (try? camera.lockForConfiguration()) != nil {
            camera.autoFocusRangeRestriction = .near
            camera.unlockForConfiguration()
        }
        device = camera
    }

    private func applyTorch(_ on: Bool) {
        guard let device, device.hasTorch, (try? device.lockForConfiguration()) != nil else { return }
        device.torchMode = on ? .on : .off
        device.unlockForConfiguration()
    }
}
