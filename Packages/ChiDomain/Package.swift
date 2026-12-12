// swift-tools-version: 6.0
// ChiDomain: chi.'s domain types and business rules, free of SwiftUI and SwiftData (docs/sd/07-architecture.md, KT-04).

import PackageDescription

let package = Package(
    name: "ChiDomain",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "ChiDomain", targets: ["ChiDomain"])
    ],
    targets: [
        .target(name: "ChiDomain"),
        .testTarget(name: "ChiDomainTests", dependencies: ["ChiDomain"])
    ]
)
