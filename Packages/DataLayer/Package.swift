// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DataLayer",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "DataLayer", targets: ["DataLayer"])],
    dependencies: [
        .package(path: "../APIContract"),
        .package(path: "../Domain"),
    ],
    targets: [
        .target(name: "DataLayer", dependencies: ["APIContract", "Domain"]),
        .testTarget(name: "DataLayerTests", dependencies: ["DataLayer"]),
    ]
)
