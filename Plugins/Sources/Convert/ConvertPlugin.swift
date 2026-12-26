import AppKit
import ConvertCore
import MagicNotchKit
import SwiftUI

/// 파일 변환 플러그인: Mac의 HEIC·WebP·MOV 등을 어디서나 열리는 JPG·PNG·MP4·GIF로 바꾼다
@objc(ConvertPlugin)
final class ConvertPlugin: NSObject, MagicNotchPlugin, PluginFileActions {
    let settings = ConvertSettings()
    let service: ConvertService
    private weak var host: (any PluginHost)?
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다. 처음에는 없음)
    private lazy var shortcuts = PluginShortcuts(host: host)
    private var window: ConvertWindowController?

    init(host: any PluginHost) {
        self.host = host
        service = ConvertService(settings: settings)
        super.init()
        service.onBatchFinished = { [weak self] outputs, failures in
            self?.finished(outputs, failures: failures)
        }
    }

    func start() {
        shortcuts.register(PluginShortcut(id: "convert.window", title: L("파일 변환 창 열기"), defaultCombo: nil)) { [weak self] in self?.showWindow() }
    }

    func stop() {
        shortcuts.unregisterAll()
        service.cancelAll()
        window?.close()
        window = nil
    }

    private func finished(_ outputs: [URL], failures: Int) {
        guard let host else { return }
        if !outputs.isEmpty {
            if settings.addToTray { host.addToFileTray(outputs) }
            if settings.revealInFinder { NSWorkspace.shared.activateFileViewerSelecting(outputs) }
            PluginEvent.post("convert.finished")
        }
        if failures > 0 {
            host.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: L("변환 실패 \(failures)개"))
        } else if !outputs.isEmpty {
            host.showPeek(symbol: "checkmark.circle.fill", tint: .green, text: L("변환 끝 · \(outputs.count)개"))
        }
    }

    /// 파일 트레이 등에서 바꾸기. 동영상은 오래 걸리니 노치에 시작을 알린다.
    private func convert(_ urls: [URL], to target: ConvertTarget) {
        let skipped = service.convert(urls, to: target)
        if service.excluded > 0 {
            host?.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: service.excludedMessage)
        } else if target.kind == .video, skipped < urls.count {
            host?.showPeek(symbol: "film", tint: .blue, text: L("\(target.title)로 바꾸는 중…"))
        }
    }

    @objc func showWindow() {
        if window == nil {
            window = ConvertWindowController(service: service) { [weak self] in
                self?.host?.openSettings(paneID: "convert")
            }
        }
        window?.show()
    }

    // MARK: 파일 트레이

    func fileActions(for urls: [URL]) -> [PluginFileAction] {
        let kinds = Set(urls.compactMap(ConvertFormats.kind(of:)))
        var actions: [PluginFileAction] = []
        if kinds.contains(.image) {
            actions.append(PluginFileAction(id: "convert.jpg", title: L("JPG로 변환"), symbol: "photo") { [weak self] in
                self?.convert($0, to: .jpg)
            })
            actions.append(PluginFileAction(id: "convert.png", title: L("PNG로 변환"), symbol: "photo") { [weak self] in
                self?.convert($0, to: .png)
            })
        }
        if kinds.contains(.video) {
            actions.append(PluginFileAction(id: "convert.mp4", title: L("MP4로 변환 (H.264)"), symbol: "film") { [weak self] in
                self?.convert($0, to: .mp4)
            })
            actions.append(PluginFileAction(id: "convert.gif", title: L("GIF로 만들기"), symbol: "photo.stack") { [weak self] in
                self?.convert($0, to: .gif)
            })
        }
        return actions
    }

    // MARK: 설정·메뉴

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "convert", title: L("파일 변환"), symbol: "arrow.triangle.2.circlepath.doc.on.clipboard") { [weak self, settings] in
            AnyView(ConvertSettingsView(settings: settings) { self?.showWindow() })
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("파일 변환…"), action: #selector(showWindow), keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: "arrow.triangle.2.circlepath.doc.on.clipboard", accessibilityDescription: nil)
        shortcuts.apply("convert.window", to: item)
        return [item]
    }
}
