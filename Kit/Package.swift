// swift-tools-version: 6.2
import PackageDescription

// 플러그인 API. 앱과 모든 플러그인이 같은 동적 라이브러리(libMagicNotchKit.dylib)를 함께 쓴다.
// 앱 번들의 Contents/Frameworks에 들어가고, 플러그인은 @rpath로 앱의 것을 찾는다.
// library evolution을 켜 두어, 나중에 API를 덧붙여도 예전에 만든 플러그인이 그대로 동작한다.
let package = Package(
    name: "MagicNotchKit",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "MagicNotchKit", type: .dynamic, targets: ["MagicNotchKit"]),
    ],
    targets: [
        .target(
            name: "MagicNotchKit",
            path: "Sources/MagicNotchKit",
            swiftSettings: [
                .swiftLanguageMode(.v5),
                .unsafeFlags(["-enable-library-evolution"]),
            ],
            linkerSettings: [.linkedFramework("Carbon")]
        ),
    ]
)
