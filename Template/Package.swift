// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "__SLUG__",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "__KIT__")],
    targets: [
        .executableTarget(name: "__EXECUTABLE__", dependencies: [
            .product(name: "NovrinKit", package: "novrin-kit"), .product(name: "NovrinUI", package: "novrin-kit"),
        ]),
    ],
    swiftLanguageModes: [.v6]
)
