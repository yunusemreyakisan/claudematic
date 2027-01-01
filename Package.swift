// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Claudematic",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ClaudematicCore"),
        .executableTarget(name: "Claudematic", dependencies: ["ClaudematicCore"]),
        .testTarget(name: "ClaudematicCoreTests", dependencies: ["ClaudematicCore"]),
    ]
)
