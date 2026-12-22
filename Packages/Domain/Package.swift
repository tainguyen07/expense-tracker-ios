// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Domain",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "Domain", targets: ["Domain"])],
    targets: [
        .target(name: "Domain", swiftSettings: [.treatAllWarnings(as: .error)]),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),
    ]
)
