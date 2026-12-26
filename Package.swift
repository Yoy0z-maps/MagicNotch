// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MagicNotch",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "MagicNotch", targets: ["MagicNotch"]),
    ],
    dependencies: [
        // 자동 업데이트 (docs/AUTO_UPDATE.md). 앱 번들의 Contents/Frameworks에 넣는다 (build.sh)
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0"),
        // 플러그인 API (동적 라이브러리). 앱 번들의 Contents/Frameworks에 넣고 플러그인과 함께 쓴다.
        .package(path: "Kit"),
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
            dependencies: [
                "MagicNotchCore",
                .product(name: "Sparkle", package: "Sparkle"),
                .product(name: "MagicNotchKit", package: "Kit"),
            ],
            path: "Sources/MagicNotch",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("IOKit"),
                .linkedFramework("Vision"),
                .linkedFramework("ServiceManagement"),
                // 번들 안의 Contents/Frameworks(Sparkle.framework, libMagicNotchKit.dylib)를 찾도록
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"]),
            ]
        ),
        .testTarget(
            name: "MagicNotchCoreTests",
            dependencies: ["MagicNotchCore"],
            path: "Tests/MagicNotchCoreTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "MagicNotchTests",
            dependencies: ["MagicNotch", .product(name: "MagicNotchKit", package: "Kit")],
            path: "Tests/MagicNotchTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
