import AppKit
import ArchiveCore
import SwiftUI
import UniformTypeIdentifiers

/// Keka처럼 작게 떠 있는 창: 파일을 끌어다 놓으면 압축하거나 푼다
@MainActor
final class CompressWindowController {
    private let window: NSPanel

    init(service: ArchiveService, settings: CompressSettings, openSettings: @escaping () -> Void) {
        window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 300),
                         styleMask: [.titled, .closable, .utilityWindow, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        window.title = L("압축")
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.isFloatingPanel = true
        window.contentView = NSHostingView(rootView: CompressDropView(service: service, settings: settings, openSettings: openSettings))
        window.center()
    }

    func show() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func close() { window.close() }
}

struct CompressDropView: View {
    let service: ArchiveService
    @Bindable var settings: CompressSettings
    let openSettings: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                DropZone(title: L("압축하기"), subtitle: L("Windows 호환 zip"), symbol: "archivebox.fill", tint: .blue) {
                    service.compress($0)
                }
                DropZone(title: L("압축 풀기"), subtitle: L("zip·7z·rar·tar 등"), symbol: "shippingbox.fill", tint: .green) {
                    service.extract($0)
                }
            }
            DropZone(title: L("깨진 이름 고치기"), subtitle: L("깨진 글자를 원래 이름으로"), symbol: "character.textbox", tint: .orange, compact: true) {
                service.repairNames($0)
            }
            statusLine
            HStack {
                Picker(L("이름 인코딩"), selection: $settings.nameEncoding) {
                    ForEach(ZipNameEncoding.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .controlSize(.small)
                .help(L("만들 zip의 파일 이름 인코딩. Windows 10 이후는 UTF-8을 읽습니다."))
                Spacer()
                Button(L("설정…"), action: openSettings).controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 380)
    }

    @ViewBuilder private var statusLine: some View {
        HStack(spacing: 8) {
            if let status = service.status {
                if let progress = service.progress {
                    ProgressView(value: progress).frame(width: 90)
                } else {
                    ProgressView().controlSize(.small)
                }
                Text(status).lineLimit(1).truncationMode(.middle)
                Spacer()
                Button(L("취소")) { service.cancel() }.controlSize(.small)
            } else {
                Text(service.lastResult ?? L("파일을 위의 칸에 끌어다 놓으세요"))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
            }
        }
        .font(.callout)
        .frame(height: 22)
    }
}

private struct DropZone: View {
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
    var compact = false
    let onDrop: ([URL]) -> Void
    @State private var targeted = false

    var body: some View {
        Group {
            if compact {
                HStack(spacing: 10) {
                    Image(systemName: symbol).font(.title3).foregroundStyle(tint)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title).font(.callout.weight(.semibold))
                        Text(subtitle).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 14)
                .frame(height: 52)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: symbol).font(.system(size: 30)).foregroundStyle(tint)
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 130)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(targeted ? tint.opacity(0.18) : Color.primary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(targeted ? tint : Color.primary.opacity(0.15), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
        )
        .contentShape(Rectangle())
        .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
            Task { @MainActor in
                var urls: [URL] = []
                for provider in providers {
                    if let url = try? await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) as? URL {
                        urls.append(url)
                    } else if let data = try? await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) as? Data,
                              let url = URL(dataRepresentation: data, relativeTo: nil) {
                        urls.append(url)
                    }
                }
                if !urls.isEmpty { onDrop(urls) }
            }
            return true
        }
    }
}
