// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MeasureEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MeasureEngine", targets: ["MeasureEngine"]),
        .library(name: "ScreenModels", targets: ["ScreenModels"]),
    ],
    targets: [
        .target(name: "MeasureEngine"),
        .target(name: "ScreenModels", dependencies: ["MeasureEngine"]),
        .testTarget(name: "MeasureEngineTests", dependencies: ["MeasureEngine"]),
        .testTarget(name: "ScreenModelsTests", dependencies: ["ScreenModels", "MeasureEngine"]),
    ]
)
