import AppKit
import ConvertCore
import SwiftUI
import UniformTypeIdentifiers

/// 작게 떠 있는 변환 창: 사진·동영상을 끌어다 놓으면 바꾼다
@MainActor
final class ConvertWindowController {
    private let window: NSPanel

    init(service: ConvertService, openSettings: @escaping () -> Void) {
        window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 420, height: 420),
                         styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        window.title = L("파일 변환")
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.isFloatingPanel = true
        window.contentMinSize = NSSize(width: 380, height: 360)
        window.contentView = NSHostingView(rootView: ConvertView(service: service, openSettings: openSettings))
        window.center()
    }

    func show() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func close() { window.close() }
}

struct ConvertView: View {
    let service: ConvertService
    let openSettings: () -> Void
    @State private var targeted = false

    var body: some View {
        @Bindable var settings = service.settings
        VStack(spacing: 12) {
            VStack(spacing: 8) {
                Image(systemName: "arrow.triangle.2.circlepath.doc.on.clipboard")
                    .font(.system(size: 30, weight: .regular))
                    .foregroundStyle(targeted ? Color.accentColor : .secondary)
                Text(L("사진·동영상을 여기에 끌어 놓으세요"))
                    .font(.headline)
                Text(L("HEIC·WebP·AVIF·RAW 사진, 아이폰 MOV 동영상 등"))
                    .font(.caption).foregroundStyle(.secondary)
                if service.excluded > 0 {
                    Text(verbatim: service.excludedMessage).font(.caption).foregroundStyle(.orange)
                } else {
                    Text(L("한 번에 \(ConvertFormats.batchLimit)개까지")).font(.caption).foregroundStyle(.secondary)
                }
                Button(L("파일 고르기…"), action: choose).controlSize(.small)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 168)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(targeted ? Color.accentColor.opacity(0.12) : Color.secondary.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(targeted ? Color.accentColor : Color.secondary.opacity(0.3),
                              style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
            .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
                loadURLs(providers) { service.convert($0) }
                return true
            }

            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 8) {
                GridRow {
                    Label(L("사진"), systemImage: "photo").foregroundStyle(.secondary)
                    Picker("", selection: $settings.imageTarget) {
                        ForEach(ConvertFormats.targets(for: .image), id: \.self) { Text(verbatim: $0.title).tag($0) }
                    }
                    .pickerStyle(.segmented).labelsHidden().fixedSize()
                    Text(settings.imageTarget.subtitle).font(.caption).foregroundStyle(.secondary)
                }
                GridRow {
                    Label(L("동영상"), systemImage: "film").foregroundStyle(.secondary)
                    Picker("", selection: $settings.videoTarget) {
                        ForEach(ConvertFormats.targets(for: .video), id: \.self) { Text(verbatim: $0.title).tag($0) }
                    }
                    .pickerStyle(.segmented).labelsHidden().fixedSize()
                    Text(settings.videoTarget.subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            .font(.callout)

            if service.jobs.isEmpty {
                Spacer(minLength: 0)
            } else {
                List {
                    ForEach(service.jobs) { job in JobRow(job: job) }
                }
                .listStyle(.inset)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack {
                if service.isWorking {
                    ProgressView().controlSize(.small)
                    Text(L("바꾸는 중…")).font(.caption).foregroundStyle(.secondary)
                    Button(L("취소")) { service.cancelAll() }.controlSize(.small)
                } else if !service.jobs.isEmpty {
                    Button(L("목록 지우기")) { service.clearFinished() }.controlSize(.small)
                }
                Spacer()
                Button(L("설정…"), action: openSettings).controlSize(.small)
            }
        }
        .padding(16)
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.image, .movie]
        guard panel.runModal() == .OK else { return }
        service.convert(panel.urls)
    }
}

private struct JobRow: View {
    let job: ConvertJob

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: job.target.symbol).foregroundStyle(.secondary).frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: job.input.lastPathComponent).lineLimit(1).truncationMode(.middle)
                switch job.state {
                case .waiting:
                    Text(L("기다리는 중 → \(job.target.title)")).font(.caption).foregroundStyle(.secondary)
                case .running:
                    ProgressView(value: job.progress).controlSize(.small)
                case .done(let url):
                    Text(verbatim: "→ " + url.lastPathComponent).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                case .failed(let message):
                    Text(verbatim: message).font(.caption).foregroundStyle(.red).lineLimit(2)
                }
            }
            Spacer()
            if case .done(let url) = job.state {
                Button { NSWorkspace.shared.activateFileViewerSelecting([url]) } label: {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.borderless)
                .help(L("Finder에서 보기"))
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            } else if case .failed = job.state {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 2)
    }
}

/// 끌어 놓은 항목에서 파일 URL을 꺼낸다
func loadURLs(_ providers: [NSItemProvider], completion: @escaping @MainActor ([URL]) -> Void) {
    let group = DispatchGroup()
    let lock = NSLock()
    var urls: [URL] = []
    for provider in providers where provider.canLoadObject(ofClass: URL.self) {
        group.enter()
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            if let url, url.isFileURL {
                lock.lock(); urls.append(url); lock.unlock()
            }
            group.leave()
        }
    }
    group.notify(queue: .main) {
        MainActor.assumeIsolated { completion(urls) }
    }
}
