import AppKit
import MagicNotchKit
import SwiftUI
import UniformTypeIdentifiers

/// 설정 → 모양: 펼친 노치 위쪽 막대 오른쪽(핀 왼쪽)에 둘 버튼 고르기
/// 켜져 있는 플러그인 화면(메모 등)과 Mac 앱 바로 가기를 넣고, 순서를 바꾸고, 뺀다.
struct HeaderBarSection: View {
    @Bindable var settings: AppSettings
    let plugins: PluginManager

    var body: some View {
        let panels = plugins.notchPanels
        let addablePanels = panels.filter { !settings.headerItems.contains(HeaderItemKey.plugin($0.id)) }
        Section {
            if settings.headerItems.isEmpty {
                Text("버튼이 없습니다. 아래에서 플러그인이나 앱을 추가하세요.")
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(settings.headerItems.enumerated()), id: \.element) { index, key in
                row(key, index: index, panels: panels)
            }
            HStack {
                Menu("추가") {
                    if addablePanels.isEmpty {
                        Text("추가할 플러그인 버튼이 없습니다")
                    } else {
                        Section("플러그인") {
                            ForEach(addablePanels) { panel in
                                Button { settings.headerItems.append(HeaderItemKey.plugin(panel.id)) } label: {
                                    Label(panel.title, systemImage: panel.symbol)
                                }
                            }
                        }
                    }
                    Divider()
                    Button("앱 고르기…", action: chooseApp)
                }
                .fixedSize()
                Spacer()
            }
        } header: {
            Text("위쪽 막대 버튼")
        } footer: {
            Text("펼친 노치에서 핀 왼쪽에 보일 버튼입니다. 지금 크기에서는 \(capacity)개까지 보이고, 넘치면 ⋯ 버튼에 모입니다. 설정은 메뉴 막대의 마법봉 아이콘을 오른쪽 클릭해 엽니다.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func row(_ key: String, index: Int, panels: [PluginNotchPanel]) -> some View {
        HStack(spacing: 10) {
            if let id = HeaderItemKey.pluginID(key) {
                if let panel = panels.first(where: { $0.id == id }) {
                    Image(systemName: panel.symbol).frame(width: 22)
                    Text(verbatim: panel.title)
                } else {
                    Image(systemName: "puzzlepiece.extension").frame(width: 22).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: id).foregroundStyle(.secondary)
                        Text("플러그인이 꺼져 있거나 지워져 보이지 않습니다").font(.caption).foregroundStyle(.secondary)
                    }
                }
            } else if let bundleID = HeaderItemKey.appBundleID(key) {
                if let app = AppShortcut.find(bundleID) {
                    Image(nsImage: AppShortcut.icon(for: app.url)).resizable().frame(width: 20, height: 20).frame(width: 22)
                    Text(verbatim: app.name)
                    Text("앱").font(.caption).foregroundStyle(.secondary)
                } else {
                    Image(systemName: "app.dashed").frame(width: 22).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: bundleID).foregroundStyle(.secondary)
                        Text("앱을 찾을 수 없습니다").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            if index >= capacity {
                Text("⋯ 안에").font(.caption).foregroundStyle(.secondary)
            }
            Button { move(index, by: -1) } label: { Image(systemName: "chevron.up") }
                .buttonStyle(.borderless)
                .disabled(index == 0)
                .help(String(localized: "앞으로"))
            Button { move(index, by: 1) } label: { Image(systemName: "chevron.down") }
                .buttonStyle(.borderless)
                .disabled(index == settings.headerItems.count - 1)
                .help(String(localized: "뒤로"))
            Button { settings.headerItems.remove(at: index) } label: { Image(systemName: "minus.circle.fill") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help(String(localized: "빼기"))
        }
    }

    /// 지금 화면·크기에서 ⋯ 없이 보이는 버튼 수 (노치가 있는 화면 기준)
    private var capacity: Int {
        let screen = NSScreen.screens.first(where: \.hasNotch) ?? NSScreen.main
        guard let screen else { return 3 }
        let geometry = NotchGeometry.make(for: screen, settings: settings)
        let total = HeaderEntry.capacity(for: geometry)
        // 넘치면 마지막 자리는 ⋯ 버튼이다
        return settings.headerItems.count > total ? total - 1 : total
    }

    private func move(_ index: Int, by offset: Int) {
        let target = index + offset
        guard settings.headerItems.indices.contains(target) else { return }
        settings.headerItems.swapAt(index, target)
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(filePath: "/Applications", directoryHint: .isDirectory)
        panel.allowsMultipleSelection = true
        panel.prompt = String(localized: "추가")
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            guard let bundleID = Bundle(url: url)?.bundleIdentifier else { continue }
            AppShortcut.forget(bundleID)
            let key = HeaderItemKey.app(bundleID)
            if !settings.headerItems.contains(key) { settings.headerItems.append(key) }
        }
    }
}
