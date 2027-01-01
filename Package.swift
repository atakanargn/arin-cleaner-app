// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Arin",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Arin", targets: ["Arin"])
    ],
    targets: [
        .executableTarget(
            name: "Arin",
            path: "Sources/Arin",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("UniformTypeIdentifiers")
            ]
        ),
        .testTarget(name: "ArinTests", dependencies: ["Arin"])
    ]
)
