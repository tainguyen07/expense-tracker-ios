// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Server",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(url: "https://github.com/vapor/vapor.git", from: "4.122.4")
    ],
    targets: [
        .executableTarget(
            name: "Server",
            dependencies: [.product(name: "Vapor", package: "vapor")],
            swiftSettings: [.treatAllWarnings(as: .error)]
        ),
        .testTarget(
            name: "ServerTests",
            dependencies: ["Server", .product(name: "VaporTesting", package: "vapor")]
        ),
    ]
)
