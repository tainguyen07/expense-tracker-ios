// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Features",
    platforms: [.iOS(.v18)],
    products: [.library(name: "Features", targets: ["Features"])],
    dependencies: [
        .package(path: "../Domain")
    ],
    targets: [
        .target(name: "Features", dependencies: ["Domain"]),
        .testTarget(name: "FeaturesTests", dependencies: ["Features"]),
    ]
)
