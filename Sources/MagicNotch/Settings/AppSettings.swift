import CoreGraphics
import Foundation
import MagicNotchCore
import Observation

extension Notification.Name {
    /// 노치 위치·크기에 영향을 주는 설정이 바뀜
    static let magicNotchLayoutSettingsChanged = Notification.Name("MagicNotch.layoutSettingsChanged")
    /// 미디어·HUD 동작 설정이 바뀜
    static let magicNotchHUDSettingsChanged = Notification.Name("MagicNotch.hudSettingsChanged")
}

/// 홈 탭 구성
enum HomeLayout: String, CaseIterable, Identifiable {
    /// Small 크기에서는 음악만, 나머지는 전체
    case auto
    /// 음악 + 상태 + 최근 복사
    case full
    /// 음악만 크게
    case musicOnly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: String(localized: "자동")
        case .full: String(localized: "home.full", defaultValue: "전체")
        case .musicOnly: String(localized: "음악만")
        }
    }
}

/// 노치 바탕 스타일
enum NotchAppearance: String, CaseIterable, Identifiable {
    /// 하드웨어 노치와 이어지는 검정
    case black
    /// macOS 26 리퀴드 글래스
    case glass

    var id: String { rawValue }

    var title: String {
        switch self {
        case .black: String(localized: "검정")
        case .glass: String(localized: "리퀴드 글래스")
        }
    }
}

/// 펼쳤을 때 크기
enum NotchSizePreset: String, CaseIterable, Identifiable {
    case small, medium, max

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .max: "Max"
        }
    }

    var expandedSize: CGSize {
        switch self {
        case .small: CGSize(width: 500, height: 230)
        case .medium: CGSize(width: 580, height: 275)
        case .max: CGSize(width: 660, height: 320)
        }
    }
}

/// UserDefaults에 저장되는 사용자 설정
@MainActor
@Observable
final class AppSettings {
    @ObservationIgnored private let defaults: UserDefaults

    // MARK: 모양
    var appearance: NotchAppearance { didSet { save(appearance.rawValue, "appearance") } }
    var sizePreset: NotchSizePreset { didSet { save(sizePreset.rawValue, "sizePreset", layout: true) } }
    var homeLayout: HomeLayout { didSet { save(homeLayout.rawValue, "homeLayout") } }

    /// 지금 홈 탭을 음악만으로 보여 줄지
    var homeShowsMusicOnly: Bool {
        switch homeLayout {
        case .auto: sizePreset == .small
        case .full: false
        case .musicOnly: true
        }
    }

    // MARK: 미디어·HUD
    var mediaEnabled: Bool { didSet { save(mediaEnabled, "mediaEnabled", hud: true) } }
    var showLiveActivity: Bool { didSet { save(showLiveActivity, "showLiveActivity") } }
    var hudEnabled: Bool { didSet { save(hudEnabled, "hudEnabled", hud: true) } }
    var replaceSystemHUD: Bool { didSet { save(replaceSystemHUD, "replaceSystemHUD", hud: true) } }
    var showConnectionPeeks: Bool { didSet { save(showConnectionPeeks, "showConnectionPeeks") } }

    // MARK: 노치
    var hoverToExpand: Bool { didSet { save(hoverToExpand, "hoverToExpand") } }
    var hoverDelay: Double { didSet { save(hoverDelay, "hoverDelay") } }
    var showPeekOnCopy: Bool { didSet { save(showPeekOnCopy, "showPeekOnCopy") } }
    var showOnDisplaysWithoutNotch: Bool { didSet { save(showOnDisplaysWithoutNotch, "showOnDisplaysWithoutNotch", layout: true) } }
    var islandWidth: Double { didSet { save(islandWidth, "islandWidth", layout: true) } }
    var islandHeight: Double { didSet { save(islandHeight, "islandHeight", layout: true) } }
    var islandTopOffset: Double { didSet { save(islandTopOffset, "islandTopOffset", layout: true) } }
    /// 펼친 노치 위쪽 막대 오른쪽(핀 왼쪽)에 둘 버튼. "plugin:<플러그인 화면 ID>" 또는 "app:<번들 ID>", 앞에서부터.
    var headerItems: [String] { didSet { save(headerItems, "notchHeaderItems") } }
    /// 위쪽 막대에 한 번 넣어 본 플러그인 화면. 새로 설치한 플러그인 버튼은 처음 한 번만 자동으로 넣는다
    /// (사용자가 뺀 버튼이 다시 생기지 않게).
    var headerKnownPanels: [String] { didSet { save(headerKnownPanels, "notchHeaderKnownPanels") } }

    // MARK: 클립보드
    var historyLimit: Int { didSet { save(historyLimit, "historyLimit") } }
    var pasteOnSelect: Bool { didSet { save(pasteOnSelect, "pasteOnSelect") } }
    var ocrEnabled: Bool { didSet { save(ocrEnabled, "ocrEnabled") } }
    /// macOS 스크린샷 파일도 클립보드 기록에 넣기 (저장 폴더를 지켜본다)
    var importScreenshots: Bool { didSet { save(importScreenshots, "importScreenshots") } }
    var skipConcealed: Bool { didSet { save(skipConcealed, "skipConcealed") } }
    var skipTransient: Bool { didSet { save(skipTransient, "skipTransient") } }
    var detectSecrets: Bool { didSet { save(detectSecrets, "detectSecrets") } }
    var maxItemMegabytes: Int { didSet { save(maxItemMegabytes, "maxItemMegabytes") } }
    var excludedBundleIDs: [String] { didSet { save(excludedBundleIDs, "excludedBundleIDs") } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            "appearance": NotchAppearance.black.rawValue,
            "sizePreset": NotchSizePreset.max.rawValue,
            "homeLayout": HomeLayout.auto.rawValue,
            "mediaEnabled": true,
            "showLiveActivity": true,
            "hudEnabled": true,
            "replaceSystemHUD": true,
            "showConnectionPeeks": true,
            "hoverToExpand": true,
            "hoverDelay": 0.15,
            "showPeekOnCopy": true,
            "showOnDisplaysWithoutNotch": true,
            "islandWidth": 190.0,
            "islandHeight": 32.0,
            "islandTopOffset": 6.0,
            "notchHeaderItems": [String](),
            "notchHeaderKnownPanels": [String](),
            "historyLimit": 500,
            "pasteOnSelect": true,
            "ocrEnabled": true,
            "importScreenshots": false,
            "skipConcealed": true,
            "skipTransient": true,
            "detectSecrets": true,
            "maxItemMegabytes": 20,
            "excludedBundleIDs": CaptureFilter.defaultExcludedBundleIDs,
        ])
        appearance = NotchAppearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .black
        sizePreset = NotchSizePreset(rawValue: defaults.string(forKey: "sizePreset") ?? "") ?? .max
        homeLayout = HomeLayout(rawValue: defaults.string(forKey: "homeLayout") ?? "") ?? .auto
        mediaEnabled = defaults.bool(forKey: "mediaEnabled")
        showLiveActivity = defaults.bool(forKey: "showLiveActivity")
        hudEnabled = defaults.bool(forKey: "hudEnabled")
        replaceSystemHUD = defaults.bool(forKey: "replaceSystemHUD")
        showConnectionPeeks = defaults.bool(forKey: "showConnectionPeeks")
        hoverToExpand = defaults.bool(forKey: "hoverToExpand")
        hoverDelay = defaults.double(forKey: "hoverDelay")
        showPeekOnCopy = defaults.bool(forKey: "showPeekOnCopy")
        showOnDisplaysWithoutNotch = defaults.bool(forKey: "showOnDisplaysWithoutNotch")
        islandWidth = defaults.double(forKey: "islandWidth")
        islandHeight = defaults.double(forKey: "islandHeight")
        islandTopOffset = defaults.double(forKey: "islandTopOffset")
        headerItems = defaults.stringArray(forKey: "notchHeaderItems") ?? []
        headerKnownPanels = defaults.stringArray(forKey: "notchHeaderKnownPanels") ?? []
        historyLimit = defaults.integer(forKey: "historyLimit")
        pasteOnSelect = defaults.bool(forKey: "pasteOnSelect")
        ocrEnabled = defaults.bool(forKey: "ocrEnabled")
        importScreenshots = defaults.bool(forKey: "importScreenshots")
        skipConcealed = defaults.bool(forKey: "skipConcealed")
        skipTransient = defaults.bool(forKey: "skipTransient")
        detectSecrets = defaults.bool(forKey: "detectSecrets")
        maxItemMegabytes = defaults.integer(forKey: "maxItemMegabytes")
        excludedBundleIDs = defaults.stringArray(forKey: "excludedBundleIDs") ?? CaptureFilter.defaultExcludedBundleIDs
    }

    /// 켜져 있는 플러그인 화면 목록이 바뀌었을 때: 처음 보는 화면의 버튼을 위쪽 막대 끝에 넣는다
    func syncHeaderPanels(_ panelIDs: [String]) {
        let new = panelIDs.filter { !headerKnownPanels.contains($0) }
        guard !new.isEmpty else { return }
        headerKnownPanels += new
        headerItems += new.map { HeaderItemKey.plugin($0) }.filter { !headerItems.contains($0) }
    }

    var captureFilter: CaptureFilter {
        CaptureFilter(
            skipConcealed: skipConcealed,
            skipTransient: skipTransient,
            detectSecrets: detectSecrets,
            excludedBundleIDs: Set(excludedBundleIDs),
            maxBytes: max(1, maxItemMegabytes) * 1024 * 1024
        )
    }

    private func save(_ value: Any, _ key: String, layout: Bool = false, hud: Bool = false) {
        defaults.set(value, forKey: key)
        if layout {
            NotificationCenter.default.post(name: .magicNotchLayoutSettingsChanged, object: nil)
        }
        if hud {
            NotificationCenter.default.post(name: .magicNotchHUDSettingsChanged, object: nil)
        }
    }
}
