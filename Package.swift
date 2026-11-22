// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DaoPack",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GameCore", targets: ["GameCore"]),
        .executable(name: "Simulator", targets: ["Simulator"]),
    ],
    targets: [
        // Pure game rules. No UIKit, SwiftUI or SpriteKit imports (ADR 0001).
        .target(name: "GameCore"),
        // Headless balance tool. Depends only on GameCore.
        .executableTarget(name: "Simulator", dependencies: ["GameCore"]),
        .testTarget(name: "GameCoreTests", dependencies: ["GameCore"]),
    ]
)
