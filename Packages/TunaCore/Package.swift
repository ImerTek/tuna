// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TunaCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "TunaCore", targets: ["TunaCore"])
    ],
    targets: [
        .target(name: "TunaCore"),
        .testTarget(name: "TunaCoreTests", dependencies: ["TunaCore"])
    ]
)
