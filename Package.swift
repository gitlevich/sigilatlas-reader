// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Markup",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Markup", targets: ["Markup"]),
        .library(name: "MarkupCore", targets: ["MarkupCore"])
    ],
    targets: [
        .target(name: "MarkupCore"),
        .executableTarget(
            name: "Markup",
            dependencies: ["MarkupCore"]
        ),
        .testTarget(
            name: "MarkupCoreTests",
            dependencies: ["MarkupCore"]
        )
    ]
)
