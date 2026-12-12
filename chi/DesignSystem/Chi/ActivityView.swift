import SwiftUI
import UIKit

/// The system share sheet for files, presented from code (W09-08, W09-09).
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context _: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_: UIActivityViewController, context _: Context) {}
}

/// A file to share, so `.sheet(item:)` can present it.
struct SharedFile: Identifiable {
    let url: URL
    var id: URL { url }
}
