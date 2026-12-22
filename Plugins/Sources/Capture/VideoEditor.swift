import AppKit
import AVFoundation
import AVKit
import SwiftUI

/// 녹화 다듬기 창: 재생, 앞뒤 잘라 내기, GIF로 내보내기
@MainActor
final class VideoEditorController: NSObject, NSWindowDelegate {
    let item: CaptureItem
    var onClose: (() -> Void)?
    private let window: NSWindow
    private let playerView = AVPlayerView()
    private weak var actions: (any CaptureItemActions)?
    private let status = VideoEditorStatus()

    init(item: CaptureItem, settings: CaptureSettings, actions: any CaptureItemActions) {
        self.item = item
        self.actions = actions
        let visible = (NSScreen.underMouse ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width = min(960, visible.width * 0.8), height = min(640, visible.height * 0.8)
        window = NSWindow(contentRect: NSRect(x: visible.midX - width / 2, y: visible.midY - height / 2, width: width, height: height),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        super.init()
        window.title = item.fileURL.lastPathComponent
        window.minSize = NSSize(width: 560, height: 380)
        window.isReleasedWhenClosed = false
        window.delegate = self
        playerView.controlsStyle = .floating
        playerView.showsFullScreenToggleButton = true
        playerView.player = AVPlayer(url: item.fileURL)

        let bar = NSHostingView(rootView: VideoEditorBar(
            status: status,
            trim: { [weak self] in self?.beginTrim() },
            gif: { [weak self] in self?.makeGIF() },
            reveal: { [weak self] in self.map { NSWorkspace.shared.activateFileViewerSelecting([$0.item.fileURL]) } }
        ))
        let stack = NSStackView(views: [playerView, bar])
        stack.orientation = .vertical
        stack.spacing = 0
        stack.alignment = .width
        bar.setContentHuggingPriority(.required, for: .vertical)
        window.contentView = stack
    }

    func showWindow() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func close() {
        playerView.player?.pause()
        window.close()
    }

    func windowWillClose(_ notification: Notification) {
        playerView.player?.pause()
        onClose?()
    }

    private func beginTrim() {
        guard playerView.canBeginTrimming else { return }
        playerView.player?.pause()
        playerView.beginTrimming { [weak self] result in
            guard result == .okButton else { return }
            MainActor.assumeIsolated { self?.applyTrim() }
        }
    }

    private func applyTrim() {
        guard let playerItem = playerView.player?.currentItem else { return }
        let duration = playerItem.duration
        let start = playerItem.reversePlaybackEndTime.isValid ? playerItem.reversePlaybackEndTime : .zero
        let end = playerItem.forwardPlaybackEndTime.isValid ? playerItem.forwardPlaybackEndTime : duration
        let range = CMTimeRange(start: start, end: end)
        let source = item.fileURL
        status.message = L("잘라 내는 중…")
        Task {
            let temp = CaptureFiles.temporaryFolder.appending(path: "trim-\(UUID().uuidString).mp4")
            let ok = await VideoTools.trim(source, range: range, to: temp)
            if ok, (try? FileManager.default.replaceItemAt(source, withItemAt: temp)) != nil {
                playerView.player = AVPlayer(url: source)
                if let thumbnail = await VideoTools.thumbnail(for: source) { item.thumbnail = thumbnail }
                status.message = L("저장했습니다")
            } else {
                try? FileManager.default.removeItem(at: temp)
                status.message = L("잘라 내지 못했습니다")
            }
        }
    }

    private func makeGIF() {
        actions?.convertToGIF(item)
    }
}

@MainActor
@Observable
final class VideoEditorStatus {
    var message = ""
}

private struct VideoEditorBar: View {
    let status: VideoEditorStatus
    let trim: () -> Void
    let gif: () -> Void
    let reveal: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(status.message).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Button(L("Finder에서 보기"), systemImage: "folder", action: reveal)
            Button(L("GIF로 내보내기"), systemImage: "photo.stack", action: gif)
            Button(L("앞뒤 잘라 내기"), systemImage: "scissors", action: trim)
                .buttonStyle(.borderedProminent)
        }
        .padding(10)
    }
}
