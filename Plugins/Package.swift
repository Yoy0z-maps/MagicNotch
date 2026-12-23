// swift-tools-version: 6.2
import PackageDescription

// 1차 플러그인 묶음. 각 제품(동적 라이브러리)이 .mnplugin 번들 하나가 된다 (plugins.sh).
// 번들에 들어갈 Info.plist·번역은 Bundles/<이름>/에 있다.
let kit = Target.Dependency.product(name: "MagicNotchKit", package: "Kit")
let v5: [SwiftSetting] = [.swiftLanguageMode(.v5)]

let package = Package(
    name: "MagicNotchPlugins",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "WindowSnap", type: .dynamic, targets: ["WindowSnap"]),
        .library(name: "MenuBarTidy", type: .dynamic, targets: ["MenuBarTidy"]),
        .library(name: "Magic", type: .dynamic, targets: ["Magic"]),
        .library(name: "Capture", type: .dynamic, targets: ["Capture"]),
        .library(name: "Compress", type: .dynamic, targets: ["Compress"]),
        .library(name: "Memo", type: .dynamic, targets: ["Memo"]),
    ],
    dependencies: [
        .package(path: "../Kit"),
    ],
    targets: [
        // 창 정렬 (Magnet 방식)
        .target(name: "WindowSnapCore", path: "Sources/WindowSnapCore", swiftSettings: v5),
        .target(name: "WindowSnap", dependencies: [kit, "WindowSnapCore"], path: "Sources/WindowSnap", swiftSettings: v5),
        .testTarget(name: "WindowSnapCoreTests", dependencies: ["WindowSnapCore"], path: "Tests/WindowSnapCoreTests", swiftSettings: v5),

        // 메뉴 막대 아이콘 숨기기 (Hidden Bar 방식. macOS 27은 메뉴 막대 허용 목록)
        .target(name: "MenuBarTidy", dependencies: [kit], path: "Sources/MenuBarTidy", swiftSettings: v5),
        .testTarget(name: "MenuBarTidyTests", dependencies: ["MenuBarTidy"], path: "Tests/MenuBarTidyTests", swiftSettings: v5),

        // 매직: 앱 창 배치(박수·근접·제스처)와 이벤트 사운드 (예전 MacMagic)
        .target(name: "Magic", dependencies: [kit], path: "Sources/Magic", swiftSettings: v5,
                linkerSettings: [.linkedFramework("IOKit")]),

        // 캡처 (CleanShot 방식): 스크린샷·스크롤 캡처·고정·주석·녹화
        .target(name: "CaptureCore", path: "Sources/CaptureCore", swiftSettings: v5),
        .target(name: "Capture", dependencies: [kit, "CaptureCore"], path: "Sources/Capture", swiftSettings: v5),
        .testTarget(name: "CaptureCoreTests", dependencies: ["CaptureCore"], path: "Tests/CaptureCoreTests", swiftSettings: v5),

        // 압축 (Keka 방식): Windows와 주고받아도 이름이 깨지지 않는 zip 만들기·풀기
        .target(name: "ArchiveCore", path: "Sources/ArchiveCore", swiftSettings: v5),
        .target(name: "Compress", dependencies: [kit, "ArchiveCore"], path: "Sources/Compress", swiftSettings: v5),
        .testTarget(name: "ArchiveCoreTests", dependencies: ["ArchiveCore"], path: "Tests/ArchiveCoreTests", swiftSettings: v5),
        .testTarget(name: "CompressTests", dependencies: ["Compress", "ArchiveCore"], path: "Tests/CompressTests", swiftSettings: v5),

        // 메모: 노치 위쪽 막대의 메모 버튼(⌃⌥N)으로 짧은 메모 (앱 1.2.0의 노치 화면 API)
        .target(name: "MemoCore", path: "Sources/MemoCore", swiftSettings: v5),
        .target(name: "Memo", dependencies: [kit, "MemoCore"], path: "Sources/Memo", swiftSettings: v5),
        .testTarget(name: "MemoCoreTests", dependencies: ["MemoCore"], path: "Tests/MemoCoreTests", swiftSettings: v5),
    ]
)
