// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "novrin-kit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "NovrinKit", targets: ["NovrinKit"]),
        .library(name: "NovrinUI", targets: ["NovrinUI"]),
    ],
    targets: [
        .target(name: "NovrinKit"),
        .target(name: "NovrinUI", dependencies: ["NovrinKit"]),
        .testTarget(name: "NovrinKitTests", dependencies: ["NovrinKit"]),
        .testTarget(name: "NovrinUITests", dependencies: ["NovrinUI"]),
    ],
    swiftLanguageModes: [.v6]
)
