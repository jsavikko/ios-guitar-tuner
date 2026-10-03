// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PitchEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PitchEngine", targets: ["PitchEngine"]),
        .library(name: "TunerCore", targets: ["TunerCore"]),
    ],
    targets: [
        .target(name: "PitchEngine"),
        .testTarget(name: "PitchEngineTests", dependencies: ["PitchEngine"]),
        .target(name: "TunerCore", dependencies: ["PitchEngine"], resources: [.process("Resources")]),
        .testTarget(name: "TunerCoreTests", dependencies: ["TunerCore"]),
    ]
)
