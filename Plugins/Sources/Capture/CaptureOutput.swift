import AppKit
import CaptureCore
import MagicNotchKit
import SwiftUI

/// 캡처한 결과를 설정대로 처리한다: 소리, 저장, 클립보드, 빠른 미리보기, 편집기
@MainActor
final class CaptureOutput {
    private let settings: CaptureSettings
    private weak var host: (any PluginHost)?
    let quickAccess: QuickAccessController
    private var editors: [EditorWindowController] = []
    private var videoEditors: [VideoEditorController] = []
    private(set) var pins: [PinWindowController] = []

    init(settings: CaptureSettings, host: any PluginHost) {
        self.settings = settings
        self.host = host
        quickAccess = QuickAccessController()
        quickAccess.actions = self
    }

    func stop() {
        quickAccess.closeAll()
        for pin in pins { pin.close() }
        pins = []
        for editor in editors { editor.close() }
        editors = []
        for editor in videoEditors { editor.close() }
        videoEditors = []
    }

    // MARK: 이미지

    func deliver(image: CGImage, scale: CGFloat, on screen: NSScreen?) {
        if settings.playSound { Self.playShutter() }
        let ext = settings.imageFormat == .png ? "png" : "jpg"
        var url = CaptureFiles.uniqueURL(in: CaptureFiles.temporaryFolder, name: CaptureFiles.screenshotName(ext: ext))
        var saved = false
        if settings.autoSave {
            do {
                try CaptureFiles.prepare(folder: settings.saveFolder)
                url = CaptureFiles.uniqueURL(in: settings.saveFolder, name: CaptureFiles.screenshotName(ext: ext))
                saved = true
            } catch {
                host?.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: L("저장 폴더에 쓸 수 없습니다"))
            }
        }
        if let data = ImageEncoder.data(image, scale: scale, format: settings.imageFormat) {
            do {
                try data.write(to: url)
            } catch {
                saved = false
                url = CaptureFiles.uniqueURL(in: CaptureFiles.temporaryFolder, name: url.lastPathComponent)
                try? data.write(to: url)
                host?.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: L("저장 폴더에 쓸 수 없습니다"))
            }
        }
        if settings.autoCopy { CapturePasteboard.copy(image: image, scale: scale) }

        let item = CaptureItem(image: image, scale: scale, fileURL: url, isSaved: saved)
        PluginEvent.post("capture.captured")
        if settings.openEditor {
            edit(item)
        } else if settings.showQuickAccess {
            quickAccess.show(item, on: screen)
        } else {
            host?.showPeek(symbol: "camera.viewfinder", tint: .green,
                           text: saved ? L("캡처를 저장했습니다") : (settings.autoCopy ? L("캡처를 복사했습니다") : L("캡처했습니다")))
        }
    }

    // MARK: 녹화

    func deliver(video url: URL, on screen: NSScreen?) async {
        let thumbnail = await VideoTools.thumbnail(for: url) ?? NSImage(systemSymbolName: "film", accessibilityDescription: nil) ?? NSImage()
        var finalURL = url
        var saved = false
        if settings.autoSave {
            do {
                try CaptureFiles.prepare(folder: settings.saveFolder)
                let target = CaptureFiles.uniqueURL(in: settings.saveFolder, name: url.lastPathComponent)
                try FileManager.default.moveItem(at: url, to: target)
                finalURL = target
                saved = true
            } catch {
                host?.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: L("저장 폴더에 쓸 수 없습니다"))
            }
        }
        if settings.autoCopy { CapturePasteboard.copy(file: finalURL) }
        let item = CaptureItem(videoURL: finalURL, thumbnail: thumbnail, isSaved: saved)
        PluginEvent.post("capture.captured")
        if settings.showQuickAccess {
            quickAccess.show(item, on: screen)
        } else {
            host?.showPeek(symbol: "record.circle", tint: .red, text: saved ? L("녹화를 저장했습니다") : L("녹화를 마쳤습니다"))
        }
    }

    static func playShutter() {
        let path = "/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/system/Screen Capture.aif"
        (NSSound(contentsOfFile: path, byReference: true) ?? NSSound(named: "Tink"))?.play()
    }
}

/// 빠른 미리보기·편집기에서 고를 수 있는 일
extension CaptureOutput: CaptureItemActions {
    func copy(_ item: CaptureItem) {
        switch item.kind {
        case .image:
            if let image = item.image { CapturePasteboard.copy(image: image, scale: item.scale) }
        case .video:
            CapturePasteboard.copy(file: item.fileURL)
        }
        host?.showPeek(symbol: "doc.on.doc.fill", tint: .blue, text: L("복사했습니다"))
    }

    func save(_ item: CaptureItem) {
        guard !item.isSaved else {
            NSWorkspace.shared.activateFileViewerSelecting([item.fileURL])
            return
        }
        do {
            try CaptureFiles.prepare(folder: settings.saveFolder)
            let target = CaptureFiles.uniqueURL(in: settings.saveFolder, name: item.fileURL.lastPathComponent)
            try FileManager.default.moveItem(at: item.fileURL, to: target)
            item.fileURL = target
            item.isSaved = true
            host?.showPeek(symbol: "checkmark.circle.fill", tint: .green, text: L("저장했습니다"))
        } catch {
            host?.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: L("저장 폴더에 쓸 수 없습니다"))
        }
    }

    func saveAs(_ item: CaptureItem) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = item.fileURL.lastPathComponent
        panel.directoryURL = settings.saveFolder
        NSApp.activate()
        guard panel.runModal() == .OK, let target = panel.url else { return }
        do {
            if FileManager.default.fileExists(atPath: target.path) {
                _ = try FileManager.default.replaceItemAt(target, withItemAt: item.fileURL)
            } else if item.isSaved {
                try FileManager.default.copyItem(at: item.fileURL, to: target)
            } else {
                try FileManager.default.moveItem(at: item.fileURL, to: target)
            }
            item.fileURL = target
            item.isSaved = true
        } catch {
            host?.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: L("저장하지 못했습니다"))
        }
    }

    func edit(_ item: CaptureItem) {
        switch item.kind {
        case .image:
            if let existing = editors.first(where: { $0.item === item }) {
                existing.showWindow()
                return
            }
            let editor = EditorWindowController(item: item, settings: settings, actions: self)
            editor.onClose = { [weak self, weak editor] in self?.editors.removeAll { $0 === editor } }
            editors.append(editor)
            editor.showWindow()
        case .video:
            if let existing = videoEditors.first(where: { $0.item === item }) {
                existing.showWindow()
                return
            }
            let editor = VideoEditorController(item: item, settings: settings, actions: self)
            editor.onClose = { [weak self, weak editor] in self?.videoEditors.removeAll { $0 === editor } }
            videoEditors.append(editor)
            editor.showWindow()
        }
    }

    func pin(_ item: CaptureItem) {
        guard let image = item.image else { return }
        pin(image: image, scale: item.scale)
    }

    func pin(image: CGImage, scale: CGFloat) {
        let pin = PinWindowController(image: image, scale: scale)
        pin.onClose = { [weak self, weak pin] in self?.pins.removeAll { $0 === pin } }
        pins.append(pin)
        pin.show()
    }

    func addToTray(_ item: CaptureItem) {
        host?.addToFileTray([item.fileURL])
    }

    func reveal(_ item: CaptureItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.fileURL])
    }

    func delete(_ item: CaptureItem) {
        if item.isSaved {
            NSWorkspace.shared.recycle([item.fileURL])
        } else {
            try? FileManager.default.removeItem(at: item.fileURL)
        }
        quickAccess.remove(item)
    }

    /// 편집기에서 저장: 같은 파일을 새 그림으로 바꾼다
    func replaceImage(of item: CaptureItem, with image: CGImage) {
        item.image = image
        item.thumbnail = NSImage(cgImage: image, size: NSSize(width: CGFloat(image.width) / item.scale, height: CGFloat(image.height) / item.scale))
        let format: CaptureSettings.ImageFormat = item.fileURL.pathExtension.lowercased() == "png" ? .png : .jpeg
        if let data = ImageEncoder.data(image, scale: item.scale, format: format) {
            try? data.write(to: item.fileURL)
        }
        if !item.isSaved { save(item) }
    }

    func convertToGIF(_ item: CaptureItem) {
        guard item.kind == .video, !item.isGIF else { return }
        host?.showPeek(symbol: "photo.stack", tint: .purple, text: L("GIF로 바꾸는 중…"))
        let source = item.fileURL
        let fps = min(settings.recordingFPS, 15)
        Task {
            let target = CaptureFiles.uniqueURL(in: source.deletingLastPathComponent(),
                                                name: source.deletingPathExtension().lastPathComponent + ".gif")
            let ok = await VideoTools.makeGIF(from: source, to: target, fps: fps, maxWidth: 1280)
            if ok {
                let thumbnail = await VideoTools.thumbnail(for: source) ?? item.thumbnail
                let gif = CaptureItem(videoURL: target, thumbnail: thumbnail, isSaved: item.isSaved)
                quickAccess.show(gif, on: nil)
                host?.showPeek(symbol: "photo.stack", tint: .purple, text: L("GIF를 만들었습니다"))
            } else {
                host?.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: L("GIF를 만들지 못했습니다"))
            }
        }
    }
}

@MainActor
protocol CaptureItemActions: AnyObject {
    func copy(_ item: CaptureItem)
    func save(_ item: CaptureItem)
    func saveAs(_ item: CaptureItem)
    func edit(_ item: CaptureItem)
    func pin(_ item: CaptureItem)
    func pin(image: CGImage, scale: CGFloat)
    func addToTray(_ item: CaptureItem)
    func reveal(_ item: CaptureItem)
    func delete(_ item: CaptureItem)
    func replaceImage(of item: CaptureItem, with image: CGImage)
    func convertToGIF(_ item: CaptureItem)
}
