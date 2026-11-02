// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "UnturtleCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "UnturtleCore", targets: ["UnturtleCore"]),
        .executable(name: "unturtle-replay", targets: ["unturtle-replay"]),
    ],
    targets: [
        .target(name: "UnturtleCore"),
        // The replay tool's scenes and runner (DECISIONS 20). The app doesn't link it.
        .target(name: "UnturtleReplay", dependencies: ["UnturtleCore"]),
        // Synthetic suite + the stock clip through Vision. PoseEstimator.swift is a symlink to the app's.
        .executableTarget(name: "unturtle-replay", dependencies: ["UnturtleCore", "UnturtleReplay"]),
        .testTarget(name: "UnturtleCoreTests", dependencies: ["UnturtleCore", "UnturtleReplay"]),
    ],
    swiftLanguageModes: [.v6]
)
