// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Server",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(path: "../Packages/APIContract"),
        .package(path: "../Packages/Domain"),
        .package(url: "https://github.com/vapor/fluent.git", from: "4.13.0"),
        .package(url: "https://github.com/vapor/fluent-sqlite-driver.git", from: "4.9.0"),
        .package(url: "https://github.com/vapor/vapor.git", from: "4.122.4"),
    ],
    targets: [
        .executableTarget(
            name: "Server",
            dependencies: [
                "APIContract",
                "Domain",
                .product(name: "Fluent", package: "fluent"),
                .product(name: "FluentSQLiteDriver", package: "fluent-sqlite-driver"),
                .product(name: "Vapor", package: "vapor"),
            ],
            swiftSettings: [.treatAllWarnings(as: .error)]
        ),
        .testTarget(
            name: "ServerTests",
            dependencies: ["Server", .product(name: "VaporTesting", package: "vapor")]
        ),
    ]
)
