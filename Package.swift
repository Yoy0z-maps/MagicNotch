// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MagicNotch",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "MagicNotch", targets: ["MagicNotch"]),
    ],
    targets: [
        // UI와 무관한 로직: 클립보드 모델, 암호화 저장소, 필터. 테스트 대상.
        .target(
            name: "MagicNotchCore",
            path: "Sources/MagicNotchCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // AppKit + SwiftUI 앱 본체
        .executableTarget(
            name: "MagicNotch",
            dependencies: ["MagicNotchCore"],
            path: "Sources/MagicNotch",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("IOKit"),
                .linkedFramework("Vision"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "MagicNotchCoreTests",
            dependencies: ["MagicNotchCore"],
            path: "Tests/MagicNotchCoreTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
