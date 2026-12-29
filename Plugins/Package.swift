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
        .library(name: "KeepAwake", type: .dynamic, targets: ["KeepAwake"]),
        .library(name: "Stopwatch", type: .dynamic, targets: ["Stopwatch"]),
        .library(name: "KeyClean", type: .dynamic, targets: ["KeyClean"]),
        .library(name: "Convert", type: .dynamic, targets: ["Convert"]),
        .library(name: "SystemMonitor", type: .dynamic, targets: ["SystemMonitor"]),
        .library(name: "Buddy", type: .dynamic, targets: ["Buddy"]),
        .library(name: "Battery", type: .dynamic, targets: ["Battery"]),
        .library(name: "EventSounds", type: .dynamic, targets: ["EventSounds"]),
        .library(name: "Workspace", type: .dynamic, targets: ["Workspace"]),
        .library(name: "Proximity", type: .dynamic, targets: ["Proximity"]),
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

        // 매직: 앱 창 배치(박수·근접·제스처)와 이벤트 사운드 (예전 MacMagic). 앱 1.0~1.2용으로만 남긴다.
        // 1.3부터는 아래 세 플러그인으로 나뉘었다.
        .target(name: "Magic", dependencies: [kit], path: "Sources/Magic", swiftSettings: v5,
                linkerSettings: [.linkedFramework("IOKit")]),
        // 이벤트 사운드: 충전기·배터리·Thunderbolt/USB·잠자기 때 소리 (예전 매직의 사운드)
        .target(name: "EventSounds", dependencies: [kit], path: "Sources/EventSounds", swiftSettings: v5,
                linkerSettings: [.linkedFramework("IOKit")]),
        // 작업 공간: 박수·손 제스처·단축키로 앱 묶음을 열고 정해 둔 자리에 (예전 매직의 앱 배치)
        .target(name: "Workspace", dependencies: [kit], path: "Sources/Workspace", swiftSettings: v5),
        // iPhone 근접 감지: 등록한 iPhone이 가까이 오면 화면 깨우기·작업 공간 열기 (예전 매직의 근접 감지)
        .target(name: "ProximityCore", path: "Sources/ProximityCore", swiftSettings: v5),
        .target(name: "Proximity", dependencies: [kit, "ProximityCore"], path: "Sources/Proximity", swiftSettings: v5),
        .testTarget(name: "ProximityCoreTests", dependencies: ["ProximityCore"], path: "Tests/ProximityCoreTests", swiftSettings: v5),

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

        // 잠자기 방지 (Amphetamine 방식): 끌 때까지·정한 시간·앱 조건
        .target(name: "KeepAwakeCore", path: "Sources/KeepAwakeCore", swiftSettings: v5),
        .target(name: "KeepAwake", dependencies: [kit, "KeepAwakeCore"], path: "Sources/KeepAwake", swiftSettings: v5,
                linkerSettings: [.linkedFramework("IOKit")]),
        .testTarget(name: "KeepAwakeCoreTests", dependencies: ["KeepAwakeCore"], path: "Tests/KeepAwakeCoreTests", swiftSettings: v5),

        // 스톱워치·포모도로·타이머
        .target(name: "StopwatchCore", path: "Sources/StopwatchCore", swiftSettings: v5),
        .target(name: "Stopwatch", dependencies: [kit, "StopwatchCore"], path: "Sources/Stopwatch", swiftSettings: v5),
        .testTarget(name: "StopwatchCoreTests", dependencies: ["StopwatchCore"], path: "Tests/StopwatchCoreTests", swiftSettings: v5),

        // 키보드 청소: 닦는 동안 키 입력 막기 (손쉬운 사용 권한)
        .target(name: "KeyClean", dependencies: [kit], path: "Sources/KeyClean", swiftSettings: v5),

        // 파일 변환: HEIC·WebP·MOV 등 → JPG·PNG·MP4(H.264)·GIF
        .target(name: "ConvertCore", path: "Sources/ConvertCore", swiftSettings: v5),
        .target(name: "Convert", dependencies: [kit, "ConvertCore"], path: "Sources/Convert", swiftSettings: v5),
        .testTarget(name: "ConvertCoreTests", dependencies: ["ConvertCore"], path: "Tests/ConvertCoreTests", swiftSettings: v5),

        // 시스템 모니터: CPU·GPU·메모리·네트워크·디스크
        .target(name: "SystemMonitorCore", path: "Sources/SystemMonitorCore", swiftSettings: v5),
        .target(name: "SystemMonitor", dependencies: [kit, "SystemMonitorCore"], path: "Sources/SystemMonitor", swiftSettings: v5,
                linkerSettings: [.linkedFramework("IOKit")]),
        .testTarget(name: "SystemMonitorCoreTests", dependencies: ["SystemMonitorCore"], path: "Tests/SystemMonitorCoreTests", swiftSettings: v5),

        // 메뉴 막대 친구 (RunCat 방식): CPU 사용량에 따라 빨라지는 메뉴 막대 캐릭터와 마법봉 이펙트 (앱 1.4.0의 메뉴 막대 그림 API)
        .target(name: "BuddyCore", path: "Sources/BuddyCore", swiftSettings: v5),
        .target(name: "Buddy", dependencies: [kit, "BuddyCore", "SystemMonitorCore"], path: "Sources/Buddy", swiftSettings: v5),
        .testTarget(name: "BuddyCoreTests", dependencies: ["BuddyCore"], path: "Tests/BuddyCoreTests", swiftSettings: v5),

        // 배터리: 상태·알림·충전 한도 보기 (충전은 바꾸지 않는다)
        .target(name: "BatteryCore", path: "Sources/BatteryCore", swiftSettings: v5),
        .target(name: "SMCRead", path: "Sources/SMCRead", linkerSettings: [.linkedFramework("IOKit")]),
        .target(name: "Battery", dependencies: [kit, "BatteryCore", "SMCRead"], path: "Sources/Battery", swiftSettings: v5,
                linkerSettings: [.linkedFramework("IOKit")]),
        .testTarget(name: "BatteryCoreTests", dependencies: ["BatteryCore"], path: "Tests/BatteryCoreTests", swiftSettings: v5),
    ]
)
