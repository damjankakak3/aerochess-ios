// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "nearby_connections",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "nearby-connections", targets: ["nearby_connections"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        // google/nearby has no usable release tags for Swift, so the commit is pinned.
        .package(
            url: "https://github.com/google/nearby.git",
            revision: "57d15d4a602de38c0394baa936f1ed33c1cb240f"
        ),
    ],
    targets: [
        .target(
            name: "nearby_connections",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "NearbyConnections", package: "nearby"),
            ]
        )
    ]
)
