// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "HeicAirDropConverter",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "HeicAirDropConverter", targets: ["HeicAirDropConverter"])
    ],
    targets: [
        .executableTarget(
            name: "HeicAirDropConverter",
            path: "Sources"
        ),
        .testTarget(
            name: "HeicAirDropConverterTests",
            dependencies: ["HeicAirDropConverter"],
            path: "Tests"
        )
    ]
)
