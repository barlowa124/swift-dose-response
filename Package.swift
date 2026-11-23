// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "DoseResponse",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "DoseResponse", targets: ["DoseResponse"]),
        .executable(name: "dosefit", targets: ["dosefit"]),
    ],
    targets: [
        .target(name: "DoseResponse"),
        .executableTarget(name: "dosefit", dependencies: ["DoseResponse"]),
        .testTarget(name: "DoseResponseTests", dependencies: ["DoseResponse"]),
    ]
)
