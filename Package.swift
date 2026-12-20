// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "Tock",
    platforms: [.macOS("26.0")],
    products: [.executable(name: "Tock", targets: ["TockApp"])],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0")
    ],
    targets: [
        .target(name: "TockCore"),
        .executableTarget(name: "TockApp", dependencies: ["TockCore", .product(name: "Sparkle", package: "Sparkle")]),
        .testTarget(name: "TockTests", dependencies: ["TockCore"])
    ]
)
