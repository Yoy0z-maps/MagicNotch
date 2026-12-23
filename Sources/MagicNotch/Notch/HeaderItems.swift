import AppKit
import MagicNotchKit

/// 위쪽 막대 항목 키 ("plugin:<ID>", "app:<번들 ID>")
enum HeaderItemKey {
    static func plugin(_ id: String) -> String { "plugin:" + id }
    static func app(_ bundleID: String) -> String { "app:" + bundleID }

    static func pluginID(_ key: String) -> String? {
        key.hasPrefix("plugin:") ? String(key.dropFirst("plugin:".count)) : nil
    }

    static func appBundleID(_ key: String) -> String? {
        key.hasPrefix("app:") ? String(key.dropFirst("app:".count)) : nil
    }
}

/// 펼친 노치 위쪽 막대 오른쪽(핀 왼쪽)의 버튼 하나: 플러그인 화면이나 Mac 앱 바로 가기
struct HeaderEntry: Identifiable {
    enum Kind {
        case plugin(PluginNotchPanel)
        case app(URL)
    }

    /// 설정에 저장된 키 ("plugin:memo", "app:com.apple.Safari")
    let id: String
    let title: String
    let kind: Kind

    /// 설정 순서대로, 지금 쓸 수 있는 것만 (꺼진 플러그인, 지운 앱은 빠진다)
    @MainActor
    static func resolve(_ keys: [String], panels: [PluginNotchPanel]) -> [HeaderEntry] {
        keys.compactMap { key in
            if let id = HeaderItemKey.pluginID(key) {
                guard let panel = panels.first(where: { $0.id == id }) else { return nil }
                return HeaderEntry(id: key, title: panel.title, kind: .plugin(panel))
            }
            if let bundleID = HeaderItemKey.appBundleID(key), let app = AppShortcut.find(bundleID) {
                return HeaderEntry(id: key, title: app.name, kind: .app(app.url))
            }
            return nil
        }
    }

    /// 위쪽 막대 오른쪽에 들어가는 버튼 수 (핀 제외). 넘치면 마지막 자리에 ⋯ 버튼을 둔다.
    /// 오른쪽 자리 = 펼친 폭의 절반 - 노치 절반 - 여백, 버튼 하나 = 26 + 간격 6
    static func capacity(for geometry: NotchGeometry) -> Int {
        let notchHalf = geometry.hasNotch ? geometry.collapsedSize.width / 2 + 4 : 4
        let region = geometry.expandedSize.width / 2 - notchHalf - 14
        return max(1, Int((region - 32) / 32))
    }
}

/// Mac 앱 바로 가기 (번들 ID → 위치·이름·아이콘). 찾은 결과는 기억해 둔다.
@MainActor
enum AppShortcut {
    struct App {
        let url: URL
        let name: String
    }

    private static var cache: [String: App?] = [:]
    private static var icons: [String: NSImage] = [:]

    static func find(_ bundleID: String) -> App? {
        if let cached = cache[bundleID] { return cached }
        let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID).map {
            App(url: $0, name: FileManager.default.displayName(atPath: $0.path).replacingOccurrences(of: ".app", with: ""))
        }
        cache[bundleID] = app
        return app
    }

    static func icon(for url: URL) -> NSImage {
        if let icon = icons[url.path] { return icon }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: 32, height: 32)
        icons[url.path] = icon
        return icon
    }

    static func open(_ url: URL) {
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    /// 설정에서 고른 앱 (Finder에서 지웠다 다시 깔았을 수 있어 캐시를 비운다)
    static func forget(_ bundleID: String) { cache[bundleID] = nil }
}
