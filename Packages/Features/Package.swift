// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Features",
    platforms: [.iOS(.v18)],
    products: [.library(name: "Features", targets: ["Features"])],
    targets: [
        .target(name: "Features", swiftSettings: [.treatAllWarnings(as: .error)])
    ]
)
