// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PitchEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PitchEngine", targets: ["PitchEngine"]),
    ],
    targets: [
        .target(name: "PitchEngine"),
        .testTarget(name: "PitchEngineTests", dependencies: ["PitchEngine"]),
    ]
)
