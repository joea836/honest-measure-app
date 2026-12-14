// swift-tools-version: 6.0
import PackageDescription

// MeasureEngine: the feet-inch-fraction maths, the keypad logic and the job solvers.
// Pure Swift with no screens and no storage, so its tests run anywhere, including Linux.
let package = Package(
    name: "MeasureEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MeasureEngine", targets: ["MeasureEngine"]),
    ],
    targets: [
        .target(name: "MeasureEngine"),
        .testTarget(name: "MeasureEngineTests", dependencies: ["MeasureEngine"]),
    ]
)
