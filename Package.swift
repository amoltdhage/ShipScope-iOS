// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ShipScope",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ShipScopeCore",
            targets: ["ShipScopeCore"]
        )
    ],
    targets: [
        .target(
            name: "ShipScopeCore",
            path: "ShipScopeCore",
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .enableUpcomingFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "ShipScopeTests",
            dependencies: ["ShipScopeCore"],
            path: "ShipScopeTests",
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .enableUpcomingFeature("StrictConcurrency")
            ]
        )
    ]
)
