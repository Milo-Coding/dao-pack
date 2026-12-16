// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DaoPack",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GameCore", targets: ["GameCore"]),
        .executable(name: "Simulator", targets: ["Simulator"]),
        .executable(name: "DaoPackWeb", targets: ["DaoPackWeb"]),
    ],
    targets: [
        // Pure game rules. No UIKit, SwiftUI or SpriteKit imports (ADR 0001).
        .target(name: "GameCore"),
        // Headless balance tool. Depends only on GameCore.
        .executableTarget(name: "Simulator", dependencies: ["GameCore"],
                          // The Favorites Play Style's measured lists, read at run time (GDD 14r).
                          exclude: ["favorites.json"]),
        // The web app's model and the JSON it draws from (ADR 0014). Depends only on GameCore.
        .target(name: "WebBridge", dependencies: ["GameCore"]),
        // The WebAssembly module the browser loads: WebBridge behind a few exported functions.
        .executableTarget(name: "DaoPackWeb", dependencies: ["WebBridge"],
                          linkerSettings: [.unsafeFlags(["-Xclang-linker", "-mexec-model=reactor", "-Xlinker", "--strip-all"], .when(platforms: [.wasi]))]),
        .testTarget(name: "WebBridgeTests", dependencies: ["WebBridge"]),
        .testTarget(name: "GameCoreTests", dependencies: ["GameCore"],
                    // Read by path, as Content/ is (TestSupport.swift).
                    exclude: ["Fixtures"]),
    ]
)
