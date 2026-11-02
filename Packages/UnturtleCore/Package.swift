// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "UnturtleCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "UnturtleCore", targets: ["UnturtleCore"]),
    ],
    targets: [
        .target(name: "UnturtleCore"),
        .testTarget(
            name: "UnturtleCoreTests",
            dependencies: ["UnturtleCore"],
            resources: [.copy("Fixtures")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
