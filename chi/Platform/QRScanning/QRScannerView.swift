import AVFoundation
import SwiftUI
import UIKit

/// The live camera picture for W02, reading codes in the middle of the screen where the viewfinder sits.
struct QRScannerView: UIViewRepresentable {
    let controller: QRScannerController

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = controller.session
        view.previewLayer.videoGravity = .resizeAspectFill
        view.onLayout = { [weak view, controller] in
            guard let view else { return }
            // A centred square a little larger than the drawn viewfinder, so slightly off-centre codes still read.
            let side = min(view.bounds.width, view.bounds.height) * 0.9
            let region = CGRect(x: view.bounds.midX - side / 2, y: view.bounds.midY - side / 2, width: side, height: side)
            controller.setRegionOfInterest(region, in: view.previewLayer)
        }
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        var onLayout: (() -> Void)?

        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var previewLayer: AVCaptureVideoPreviewLayer {
            // layerClass above makes this cast always succeed.
            layer as! AVCaptureVideoPreviewLayer // swiftlint:disable:this force_cast
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            onLayout?()
        }
    }
}
