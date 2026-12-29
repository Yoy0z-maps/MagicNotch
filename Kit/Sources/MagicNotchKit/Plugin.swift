import AppKit
import SwiftUI

/// Magic Notch 플러그인 API
///
/// 플러그인은 `.mnplugin` 번들이다.
/// - `Contents/MacOS/<실행 파일>`: 이 라이브러리에 링크한 동적 라이브러리
/// - `Contents/Info.plist`: `NSPrincipalClass`(아래 `MagicNotchPlugin`을 따르는 NSObject 하위 클래스)와
///   `MNPluginID`, `MNPluginAPIVersion`, `MNPluginSymbol`, `MNPluginSummary` 등
/// - `Contents/Resources/<언어>.lproj/`: 플러그인 자체의 번역 (`Localizable.strings`, `InfoPlist.strings`)
///
/// 앱과 같은 개발자 인증서(Team ID)로 서명한 플러그인만 불러온다 (Hardened Runtime의 라이브러리 검증).
public enum MagicNotchKit {
    /// 플러그인 API 버전. 예전 플러그인이 동작하지 않게 바꿀 때만 올린다.
    /// 플러그인 Info.plist의 `MNPluginAPIVersion`이 이 값과 같아야 불러온다.
    public static let apiVersion = 1
}

/// 플러그인의 주 클래스가 따르는 프로토콜. 주 클래스는 `@objc(이름)`을 붙인 `NSObject` 하위 클래스여야 한다.
@MainActor
public protocol MagicNotchPlugin: AnyObject {
    /// 불러온 뒤 한 번 만든다. 여기서는 아직 아무것도 켜지 않는다.
    init(host: any PluginHost)
    /// 켤 때 (앱 시작, 설정에서 켜기, 설치 직후). `stop()` 뒤에 다시 불릴 수 있다.
    func start()
    /// 끌 때 (설정에서 끄기, 제거). 단축키·모니터·창·메뉴 막대 항목을 모두 정리한다.
    func stop()
    /// 설정 창 사이드바에 들어갈 화면
    var settingsPanes: [PluginSettingsPane] { get }
    /// 메뉴 막대(마법봉) 메뉴에 넣을 항목. 켜져 있을 때만 불린다.
    func menuItems() -> [NSMenuItem]
}

extension MagicNotchPlugin {
    public var settingsPanes: [PluginSettingsPane] { [] }
    public func menuItems() -> [NSMenuItem] { [] }
}

/// 플러그인이 설정 창에 더하는 화면 하나
public struct PluginSettingsPane: Identifiable {
    public let id: String
    public let title: String
    public let symbol: String
    public let content: @MainActor () -> AnyView

    public init(id: String, title: String, symbol: String, content: @escaping @MainActor () -> AnyView) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.content = content
    }
}

/// 앱이 플러그인에 내주는 기능
@MainActor
public protocol PluginHost: AnyObject {
    /// 앱 버전 (예: "1.0.0")
    var appVersion: String { get }
    /// 노치 옆에 짧은 알림을 띄운다
    func showPeek(symbol: String, tint: Color, text: String)
    /// 손쉬운 사용 권한이 있는지
    var isAccessibilityTrusted: Bool { get }
    /// 손쉬운 사용 권한을 요청한다. macOS 요청 창이 뜨지 않으면 시스템 설정의 손쉬운 사용을 연다 (1.3.0부터. 그 전에는 노치 알림만)
    func requestAccessibility()
    /// 파일 트레이에 파일을 담는다
    func addToFileTray(_ urls: [URL])
    /// `menuItems()`가 바뀌었을 때 부른다
    func setNeedsMenuUpdate()
    /// 설정 창을 연다. `paneID`가 있으면 그 화면으로
    func openSettings(paneID: String?)
    /// 노치를 펼쳐 플러그인 화면(`PluginNotchPanel.id`)을 보여 주고 입력을 받을 수 있게 한다.
    /// 이미 그 화면이 펼쳐져 있으면 접는다. (Magic Notch 1.2.0부터)
    func toggleNotchPanel(id: String)
    /// 접힌 노치 양옆에 계속 보이는 표시를 켜거나(`activity`) 끈다(`nil`). (Magic Notch 1.3.0부터)
    /// `id`는 플러그인 ID이거나 "플러그인 ID."으로 시작해야 한다. 플러그인을 끄면 앱이 지운다.
    func setLiveActivity(_ activity: PluginLiveActivity?, id: String)
    /// 단축키를 앱에 맡긴다 (Magic Notch 1.3.0부터). 앱이 사용자가 고른 조합으로 등록하고, 누르면 `action`을 부른다.
    /// 사용자는 설정 → 단축키에서 조합을 바꾸거나 끄며, 앱은 macOS·다른 앱의 단축키와 겹치는지 알려 준다.
    /// 같은 `id`로 다시 부르면 바꾼다. 플러그인을 끄면 앱이 지운다.
    func registerShortcut(_ shortcut: PluginShortcut, action: @escaping @MainActor () -> Void)
    /// 맡긴 단축키를 내린다 (설정에서 그 기능을 끈 경우 등)
    func unregisterShortcut(id: String)
    /// 지금 쓰는 조합. 사용자가 껐거나 맡기지 않았으면 nil
    func currentShortcut(id: String) -> KeyCombo?
    /// 설정의 단축키 화면을 연다
    func openShortcutSettings()
    /// 메뉴 막대의 마법봉 자리에 보일 그림을 바꾼다. `nil`이면 원래 마법봉으로 돌아간다. (Magic Notch 1.4.0부터)
    /// 움직이는 그림은 프레임마다 다시 부른다. 높이는 18pt 이하, 너비는 그림에 맞춰진다. 클릭 동작은 그대로다.
    /// `id`는 플러그인 ID이거나 "플러그인 ID."으로 시작해야 한다. 플러그인을 끄면 앱이 되돌린다.
    func setMenuBarIcon(_ image: NSImage?, id: String)
}

extension PluginHost {
    public func toggleNotchPanel(id: String) {}
    public func setLiveActivity(_ activity: PluginLiveActivity?, id: String) {}
    public func registerShortcut(_ shortcut: PluginShortcut, action: @escaping @MainActor () -> Void) {}
    public func unregisterShortcut(id: String) {}
    public func currentShortcut(id: String) -> KeyCombo? { nil }
    public func openShortcutSettings() { openSettings(paneID: "shortcuts") }
    public func setMenuBarIcon(_ image: NSImage?, id: String) {}
}

/// 접힌 노치 양옆에 계속 보이는 표시 (타이머 남은 시간, 잠자기 방지 중 등). Magic Notch 1.3.0부터.
/// 왼쪽 날개에 아이콘, 오른쪽 날개에 짧은 글이나 흐르는 시간이 보인다.
/// 여러 플러그인이 켜면 가장 나중에 켠 것이 보이고, 재생 중인 음악보다 앞선다.
public struct PluginLiveActivity: Equatable {
    public var symbol: String
    public var tint: Color
    /// 오른쪽 날개의 짧은 글 (`timerInterval`이 있으면 쓰지 않는다)
    public var text: String
    /// 있으면 오른쪽 날개에 흐르는 시간을 앱이 직접 그린다 (매초 다시 보낼 필요 없음).
    /// `countsDown`이 true면 끝까지 남은 시간, false면 시작부터 지난 시간.
    public var timerInterval: ClosedRange<Date>?
    public var countsDown: Bool
    /// 0...1이면 아이콘 둘레에 진행 고리 (`timerInterval`과 `countsDown`이 있으면 앱이 계산한다)
    public var progress: Double?
    /// 누르면 펼칠 플러그인 화면 (`PluginNotchPanel.id`). 없으면 노치를 그냥 펼친다.
    public var panelID: String?

    public init(symbol: String, tint: Color = .white, text: String = "",
                timerInterval: ClosedRange<Date>? = nil, countsDown: Bool = false,
                progress: Double? = nil, panelID: String? = nil) {
        self.symbol = symbol
        self.tint = tint
        self.text = text
        self.timerInterval = timerInterval
        self.countsDown = countsDown
        self.progress = progress
        self.panelID = panelID
    }
}

/// 플러그인이 앱에 알리는 일 (환영 화면의 "직접 해 보기" 확인 등)
public enum PluginEvent {
    public static let notification = Notification.Name("MagicNotch.pluginEvent")
    public static let nameKey = "name"

    /// 예: `PluginEvent.post("windowsnap.arranged")`
    @MainActor
    public static func post(_ name: String) {
        NotificationCenter.default.post(name: notification, object: nil, userInfo: [nameKey: name])
    }
}

// MARK: 파일

/// 파일을 여는 플러그인 (Finder의 "다음으로 열기 → Magic Notch", Dock·앱 아이콘에 끌어 놓기).
/// 앱의 Info.plist에 그 형식이 문서 유형으로 들어 있어야 Finder 메뉴에 보인다 (지금은 압축 파일).
@MainActor
public protocol PluginFileOpening: AnyObject {
    /// 열 수 있는 확장자 (소문자, 점 없이. 예: "zip", "tar.gz"는 "gz")
    var openableFileExtensions: Set<String> { get }
    func openFiles(_ urls: [URL])
}

/// 파일 트레이 항목의 오른쪽 클릭 메뉴 등에 더하는 동작
public struct PluginFileAction: Identifiable {
    public let id: String
    public let title: String
    public let symbol: String
    public let perform: @MainActor ([URL]) -> Void

    public init(id: String, title: String, symbol: String, perform: @escaping @MainActor ([URL]) -> Void) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.perform = perform
    }
}

@MainActor
public protocol PluginFileActions: AnyObject {
    /// 이 파일들에 쓸 수 있는 동작 (없으면 빈 배열)
    func fileActions(for urls: [URL]) -> [PluginFileAction]
}

// MARK: 노치 화면

/// 노치 위쪽 막대(핀 왼쪽)의 버튼과, 누르면 노치 안에 보일 플러그인 화면 (Magic Notch 1.2.0부터)
public struct PluginNotchPanel: Identifiable {
    public let id: String
    /// 버튼에 마우스를 올리면 보이는 이름
    public let title: String
    public let symbol: String
    public let content: @MainActor (PluginNotchContext) -> AnyView

    public init(id: String, title: String, symbol: String,
                content: @escaping @MainActor (PluginNotchContext) -> AnyView) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.content = content
    }
}

/// 노치 화면이 쓰는 앱 기능. 노치(디스플레이)마다 하나씩 있다.
@MainActor
public final class PluginNotchContext {
    /// true인 동안은 마우스가 노치 밖으로 나가도 접지 않는다 (글을 쓰는 중 등).
    /// 노치가 접히면 앱이 false로 되돌린다.
    public var keepsOpen = false
    private let collapseHandler: @MainActor () -> Void

    public init(collapse: @escaping @MainActor () -> Void) {
        collapseHandler = collapse
    }

    /// 노치를 접는다
    public func collapse() { collapseHandler() }
}

/// 노치 위쪽 막대에 버튼을 두는 플러그인. 켜져 있을 때만 보인다.
@MainActor
public protocol PluginNotchPanels: AnyObject {
    var notchPanels: [PluginNotchPanel] { get }
}
