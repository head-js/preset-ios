// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "PresetIOS",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "PresetIOSPermission", targets: ["PresetIOSPermission"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparrowcode/PermissionsKit.git", exact: "12.0.0"),
    ],
    targets: [
        .target(
            name: "PresetIOSPermission",
            dependencies: [
                .product(name: "LocationPermission", package: "PermissionsKit"),
            ],
            path: "PresetIOSPermission/Sources/PresetIOSPermission",
            resources: [.copy("Resources/LocationUsage.plist")]
        ),
    ],
    swiftLanguageModes: [.v5]
)
