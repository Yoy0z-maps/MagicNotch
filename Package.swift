// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MMNotch",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "MMNotch", targets: ["MMNotch"]),
    ],
    targets: [
        // UI와 무관한 로직: 클립보드 모델, 암호화 저장소, 필터. 테스트 대상.
        .target(
            name: "MMNotchCore",
            path: "Sources/MMNotchCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // AppKit + SwiftUI 앱 본체
        .executableTarget(
            name: "MMNotch",
            dependencies: ["MMNotchCore"],
            path: "Sources/MMNotch",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("IOKit"),
                .linkedFramework("Vision"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "MMNotchCoreTests",
            dependencies: ["MMNotchCore"],
            path: "Tests/MMNotchCoreTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
