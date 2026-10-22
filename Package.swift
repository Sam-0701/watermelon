// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Watermelon",
    platforms: [
        .macOS(.v15)  // Target macOS 26 (Tahoe) for Liquid Glass; .v15 is the closest SPM constant
    ],
    products: [
        .executable(name: "Watermelon", targets: ["Watermelon"]),
    ],
    targets: [
        .executableTarget(
            name: "Watermelon",
            path: "Watermelon",
            resources: [
                .copy("Resources")
            ]
        ),
        .testTarget(
            name: "WatermelonTests",
            dependencies: ["Watermelon"],
            path: "WatermelonTests"
        ),
    ]
)
