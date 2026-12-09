// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "BurrowApp",
    defaultLocalization: "en",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "BurrowUI", targets: ["BurrowUI"])
    ],
    dependencies: [
        .package(path: "../../Vendor/burrow/apple")
    ],
    targets: [
        .target(
            name: "BurrowUI",
            dependencies: [
                .product(name: "BurrowModel", package: "apple"),
                .product(name: "BurrowKit", package: "apple")
            ]
        ),
        .testTarget(name: "BurrowUITests", dependencies: ["BurrowUI"])
    ],
    swiftLanguageModes: [.v6]
)
