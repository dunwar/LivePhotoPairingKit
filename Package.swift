// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LivePhotoPairingKit",
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15),
        .tvOS(.v13),
        .watchOS(.v6)
    ],
    products: [
        .library(name: "LivePhotoPairingKit", targets: ["LivePhotoPairingKit"]),
        .executable(name: "livephoto-pair-check", targets: ["livephoto-pair-check"])
    ],
    targets: [
        .target(name: "LivePhotoPairingKit"),
        .executableTarget(name: "livephoto-pair-check", dependencies: ["LivePhotoPairingKit"]),
        .testTarget(name: "LivePhotoPairingKitTests", dependencies: ["LivePhotoPairingKit"])
    ]
)
