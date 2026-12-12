// swift-tools-version: 6.0
// ChiData: SwiftData storage, repositories, settings and backup for chi. (docs/pd/03-data.md, PD-1-07).
// Depends on ChiDomain and Apple frameworks only; never on SwiftUI or the app's features.

import PackageDescription

let package = Package(
    name: "ChiData",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "ChiData", targets: ["ChiData"])
    ],
    dependencies: [
        .package(path: "../ChiDomain")
    ],
    targets: [
        .target(name: "ChiData", dependencies: ["ChiDomain"]),
        .testTarget(name: "ChiDataTests", dependencies: ["ChiData"])
    ]
)
