// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "PresetAppDependencies",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "PresetAppDependencies", targets: ["PresetAppDependencies"]),
    ],
    dependencies: [
        .package(url: "https://github.com/head-js/preset-ios.git", exact: "0.0.1"),
    ],
    targets: [
        .target(
            name: "PresetAppDependencies",
            dependencies: [
                .product(name: "PresetIOSPermission", package: "preset-ios"),
            ]
        ),
    ]
)
