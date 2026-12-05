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
        .executableTarget(name: "Simulator", dependencies: ["GameCore"],
                          // The Favorites Play Style's measured lists, read at run time (GDD 14r).
                          exclude: ["favorites.json"]),
        .testTarget(name: "GameCoreTests", dependencies: ["GameCore"],
                    // Read by path, as Content/ is (TestSupport.swift).
                    exclude: ["Fixtures"]),
    ]
)
