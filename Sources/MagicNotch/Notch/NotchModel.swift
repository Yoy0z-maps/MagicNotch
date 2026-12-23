import AppKit
import MagicNotchCore
import MagicNotchKit
import Observation
import SwiftUI

/// 디스플레이 한 대의 노치 치수 (모두 포인트, AppKit 화면 좌표: 원점 왼쪽 아래)
struct NotchGeometry: Equatable {
    /// 실제 노치가 있는 화면인지. 없으면 다이내믹 아일랜드 모양.
    var hasNotch: Bool
    /// 접힌 상태 크기 (노치 화면은 하드웨어 노치 크기)
    var collapsedSize: CGSize
    /// 화면 위쪽에서 떨어진 거리 (아일랜드만)
    var topOffset: CGFloat
    var expandedSize: CGSize
    var screenFrame: CGRect

    /// 피크 상태에서 노치 양옆으로 늘어나는 폭
    static let peekWing: CGFloat = 96
    /// 재생 중 표시(앨범 아트·이퀄라이저)가 노치 양옆으로 늘어나는 폭
    static let activityWing: CGFloat = 42
    /// 플러그인 표시(타이머 등)가 노치 양옆으로 늘어나는 폭 (오른쪽에 "1:24:13"이 들어가게)
    static let pluginActivityWing: CGFloat = 60
    /// 펼친 모양 아래·옆 그림자 여유
    static let shadowPadding: CGFloat = 28

    var peekSize: CGSize {
        CGSize(width: collapsedSize.width + Self.peekWing * 2, height: collapsedSize.height)
    }

    /// 펼쳤을 때 위쪽 막대 높이: 노치 화면은 노치 높이에 맞춘다
    var headerHeight: CGFloat { hasNotch ? max(collapsedSize.height, 28) : 34 }

    var windowFrame: CGRect {
        let width = expandedSize.width + Self.shadowPadding * 2
        let height = expandedSize.height + topOffset + Self.shadowPadding
        return CGRect(x: screenFrame.midX - width / 2, y: screenFrame.maxY - height, width: width, height: height)
    }

    /// 상태별 모양의 화면 좌표 사각형
    func rect(for size: CGSize) -> CGRect {
        CGRect(x: screenFrame.midX - size.width / 2,
               y: screenFrame.maxY - topOffset - size.height,
               width: size.width, height: size.height)
    }

    @MainActor
    static func make(for screen: NSScreen, settings: AppSettings) -> NotchGeometry {
        let frame = screen.frame
        let preset = settings.sizePreset.expandedSize
        let expanded = CGSize(width: min(preset.width, frame.width - 40), height: min(preset.height, frame.height * 0.6))
        let notchHeight = screen.safeAreaInsets.top
        if notchHeight > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            let notchWidth = frame.width - left.width - right.width
            return NotchGeometry(
                hasNotch: true,
                collapsedSize: CGSize(width: notchWidth, height: notchHeight),
                topOffset: 0,
                expandedSize: expanded,
                screenFrame: frame
            )
        }
        return NotchGeometry(
            hasNotch: false,
            collapsedSize: CGSize(width: settings.islandWidth, height: settings.islandHeight),
            topOffset: settings.islandTopOffset,
            expandedSize: expanded,
            screenFrame: frame
        )
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }

    var hasNotch: Bool { safeAreaInsets.top > 0 && auxiliaryTopLeftArea != nil }
}

/// 잠깐 노치 양옆에 띄우는 알림 (복사됨, 충전, 볼륨·밝기 HUD 등)
struct NotchPeek: Equatable {
    enum Kind: String {
        case clipboard, power, volume, brightness, network, vpn, audioDevice, layout, update, plugin
    }

    /// 같은 종류가 연달아 오면 새로 튀어나오지 않고 내용만 바뀐다
    var kind: Kind
    var symbol: String
    var tint: Color
    /// 오른쪽 날개의 짧은 글
    var text: String?
    /// 0...1이면 오른쪽 날개에 막대로 표시 (볼륨·밝기)
    var progress: Double?
}

enum NotchTab: String, CaseIterable, Identifiable {
    case home, clipboard, tray
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: String(localized: "홈")
        case .clipboard: String(localized: "클립보드")
        case .tray: String(localized: "파일 트레이")
        }
    }

    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .clipboard: "doc.on.clipboard.fill"
        case .tray: "tray.full.fill"
        }
    }
}

/// 클립보드 탭 화면 상태 (검색어, 필터, 선택 줄)
@MainActor
@Observable
final class ClipboardPanelState {
    var query = ""
    var filter: ClipboardFilter = .all
    var selectedIndex = 0
    var editingTagsFor: UUID?
    /// 값이 바뀌면 검색창에 포커스
    var focusRequest = 0

    func reset() {
        query = ""
        filter = .all
        selectedIndex = 0
        editingTagsFor = nil
    }
}

/// 노치 창 하나의 상태
@MainActor
@Observable
final class NotchViewModel {
    enum State: Equatable {
        case collapsed, peek, expanded
    }

    var state: State = .collapsed
    var tab: NotchTab = .home
    var peek: NotchPeek?
    /// 펼친 화면을 붙여 둘지. 접힐 때 SwiftUI의 사라짐 효과에 맡기면 가끔 효과가 멈춰서,
    /// 접힌 노치 안에 펼친 화면(클립보드 목록 등)이 잘린 채 남는다. 그래서 투명도로 숨기고, 접는 애니메이션이
    /// 끝난 뒤 애니메이션 없이 떼어 낸다 (NotchWindowController).
    var expandedContentMounted = false
    var geometry: NotchGeometry
    var isDropTargeted = false
    /// 사용자가 핀을 눌러 열어 둔 상태 (마우스가 나가도 안 접힘)
    var keepOpen = false
    /// 단축키로 열었는지 (마우스가 밖에 있어도 접지 않음)
    var openedByKeyboard = false
    /// 탭 대신 보여 주는 플러그인 화면 (노치 위쪽 막대의 플러그인 버튼)
    var pluginPanelID: String?

    let clipboardState = ClipboardPanelState()
    let services: AppServices

    /// 컨트롤러가 채워 넣는 동작들
    @ObservationIgnored var requestCollapse: () -> Void = {}
    @ObservationIgnored var requestExpand: (NotchTab?) -> Void = { _ in }
    /// 노치 창이 키보드 입력을 받게 한다 (플러그인 화면의 글 입력)
    @ObservationIgnored var requestFocus: () -> Void = {}
    /// 노치를 펼치고 플러그인 화면을 보인다 (접힌 노치 옆 플러그인 표시를 눌렀을 때)
    @ObservationIgnored var requestPluginPanel: (String) -> Void = { _ in }

    /// 플러그인 화면이 쓰는 앱 기능 (글을 쓰는 동안 열어 두기, 접기)
    @ObservationIgnored private(set) lazy var pluginContext = PluginNotchContext { [weak self] in
        self?.requestCollapse()
    }
    #if DEBUG
    /// 스냅샷·스토어 그림용 플러그인 화면 (설치된 플러그인 대신)
    @ObservationIgnored var debugPluginPanels: [PluginNotchPanel]?
    /// 스토어 그림용 접힌 노치 옆 표시
    @ObservationIgnored var debugLiveActivity: PluginLiveActivity?
    #endif

    /// 노치 위쪽 막대에 버튼을 둔 플러그인 화면들
    var pluginPanels: [PluginNotchPanel] {
        #if DEBUG
        if let debugPluginPanels { return debugPluginPanels }
        #endif
        return services.plugins.notchPanels
    }

    /// 위쪽 막대 오른쪽(핀 왼쪽)의 버튼: 설정에서 고른 플러그인 화면과 앱 바로 가기
    var headerEntries: [HeaderEntry] {
        var keys = services.settings.headerItems
        #if DEBUG
        // 스토어 그림: 고른 적 없는 임시 설정이면 그림용 플러그인 버튼을 모두 보인다
        if let debugPluginPanels, keys.isEmpty { keys = debugPluginPanels.map { HeaderItemKey.plugin($0.id) } }
        #endif
        return HeaderEntry.resolve(keys, panels: pluginPanels)
    }

    /// 위쪽 막대에서 빼기 (버튼 오른쪽 클릭)
    func removeHeaderItem(_ key: String) {
        services.settings.headerItems.removeAll { $0 == key }
    }

    /// 지금 보여 주는 플러그인 화면 (플러그인을 끄면 nil이 되어 탭으로 돌아간다)
    var activePluginPanel: PluginNotchPanel? {
        guard let pluginPanelID else { return nil }
        return pluginPanels.first { $0.id == pluginPanelID }
    }

    /// 탭 버튼을 눌렀을 때
    func showTab(_ tab: NotchTab) {
        pluginPanelID = nil
        pluginContext.keepsOpen = false
        self.tab = tab
    }

    /// 플러그인 버튼을 눌렀을 때: 그 화면을 보이거나, 이미 보이면 탭으로 돌아간다
    func togglePluginPanel(_ id: String) {
        if pluginPanelID == id {
            pluginPanelID = nil
            pluginContext.keepsOpen = false
        } else {
            pluginPanelID = id
            requestFocus()
        }
    }

    init(geometry: NotchGeometry, services: AppServices) {
        self.geometry = geometry
        self.services = services
    }

    /// 음악이 재생 중이면 접힌 상태에서도 양옆에 앨범 아트·이퀄라이저를 보여준다
    var showsLiveActivity: Bool {
        let settings = services.settings
        return settings.mediaEnabled && settings.showLiveActivity
            && services.media.isPlaying && services.media.track != nil
    }

    /// 플러그인이 띄운 접힌 노치 옆 표시 (타이머 등). 음악보다 앞선다.
    var pluginLiveActivity: PluginLiveActivity? {
        #if DEBUG
        if let debugLiveActivity { return debugLiveActivity }
        #endif
        return services.plugins.currentLiveActivity
    }

    /// 접힌 상태에서 노치 양옆으로 늘어나는 폭 (표시가 없으면 0)
    var collapsedWing: CGFloat {
        if pluginLiveActivity != nil { return NotchGeometry.pluginActivityWing }
        return showsLiveActivity ? NotchGeometry.activityWing : 0
    }

    var currentSize: CGSize {
        switch state {
        case .collapsed:
            return CGSize(width: geometry.collapsedSize.width + collapsedWing * 2,
                          height: geometry.collapsedSize.height)
        case .peek: return geometry.peekSize
        case .expanded: return geometry.expandedSize
        }
    }

    /// 노치 화면: 위쪽이 바깥으로 휘는 모서리, 아래는 둥근 모서리
    var topRadius: CGFloat {
        guard geometry.hasNotch else { return 0 }
        return state == .expanded ? 14 : 6
    }

    var bottomRadius: CGFloat {
        switch state {
        case .expanded: return geometry.hasNotch ? 26 : 28
        case .peek, .collapsed: return geometry.hasNotch ? 10 : geometry.collapsedSize.height / 2
        }
    }

    /// 클립보드 항목 선택 → 붙여넣기
    func choose(_ item: ClipboardItem, plainTextOnly: Bool = false) {
        let paste = services.settings.pasteOnSelect
        requestCollapse()
        services.clipboard.use(item, paste: paste, plainTextOnly: plainTextOnly)
    }

    func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        let fileProviders = providers.filter { $0.canLoadObject(ofClass: URL.self) }
        guard !fileProviders.isEmpty else { return false }
        for provider in fileProviders {
            _ = provider.loadObject(ofClass: URL.self) { [weak self] url, _ in
                guard let url, url.isFileURL else { return }
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        self?.services.tray.add([url])
                        self?.tab = .tray
                    }
                }
            }
        }
        return true
    }
}
