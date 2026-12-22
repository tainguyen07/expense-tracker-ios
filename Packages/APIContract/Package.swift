// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "APIContract",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "APIContract", targets: ["APIContract"])],
    targets: [
        .target(name: "APIContract")
    ]
)
