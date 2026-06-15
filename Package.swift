// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "GreenClipper",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "GreenClipper",
            targets: ["GreenClipper"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "1.0.0")
    ],
    targets: [
        .executableTarget(
            name: "GreenClipper",
            dependencies: [
                "KeyboardShortcuts"
            ],
            path: "Sources/GreenClipper",
            linkerSettings: [
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AudioToolbox")
            ]
        )
    ]
)
