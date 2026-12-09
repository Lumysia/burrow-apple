// swift-tools-version: 6.2
import Foundation
import PackageDescription

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../..").standardized
let pin = (try? String(contentsOf: root.appendingPathComponent("BURROW_VERSION"), encoding: .utf8))?
    .trimmingCharacters(in: .whitespacesAndNewlines) ?? "missing"

let package = Package(
    name: "BurrowApp",
    defaultLocalization: "en",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "BurrowUI", targets: ["BurrowUI"])
    ],
    dependencies: [
        .package(path: "../../Vendor/burrow-\(pin)/apple")
    ],
    targets: [
        .target(
            name: "BurrowUI",
            dependencies: [
                .product(name: "BurrowModel", package: "BurrowKit"),
                .product(name: "BurrowKit", package: "BurrowKit")
            ]
        ),
        .testTarget(name: "BurrowUITests", dependencies: ["BurrowUI"])
    ],
    swiftLanguageModes: [.v6]
)
