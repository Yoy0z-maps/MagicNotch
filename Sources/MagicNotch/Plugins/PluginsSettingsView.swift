import AppKit
import MagicNotchCore
import SwiftUI

/// 설정 → 플러그인: 설치된 플러그인 켜기·끄기·업데이트·제거, 새 플러그인 설치
struct PluginsSettingsView: View {
    let plugins: PluginManager
    /// 플러그인 스토어 열기 (nil이면 처음 화면)
    let openStore: (String?) -> Void
    @State private var pendingRemoval: InstalledPlugin?
    private var languages: [String] { Bundle.main.preferredLocalizations }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "puzzlepiece.extension.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.purple)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("플러그인 스토어").font(.headline)
                        Text("플러그인을 찾아보고 소개와 스크린샷을 본 뒤 설치하세요.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("스토어 열기") { openStore(nil) }
                        .buttonStyle(.borderedProminent)
                }
            }
            if plugins.safeMode {
                Section {
                    Label("안전 모드로 실행 중이라 플러그인을 불러오지 않았습니다. 다시 시작하면 평소대로 불러옵니다.",
                          systemImage: "exclamationmark.shield.fill")
                        .foregroundStyle(.orange)
                }
            }
            if plugins.needsRestart {
                Section {
                    HStack {
                        Label("업데이트한 플러그인은 Magic Notch를 다시 시작하면 적용됩니다.", systemImage: "arrow.clockwise.circle.fill")
                            .foregroundStyle(.blue)
                        Spacer()
                        Button("지금 다시 시작") { plugins.relaunch() }
                    }
                }
            }

            Section {
                if plugins.installed.isEmpty {
                    Text("아직 설치한 플러그인이 없습니다.")
                        .foregroundStyle(.secondary)
                }
                ForEach(plugins.installed) { plugin in
                    InstalledPluginRow(plugin: plugins.installed.first { $0 === plugin } ?? plugin,
                                       plugins: plugins,
                                       update: plugins.availableUpdate(for: plugin),
                                       onRemove: { pendingRemoval = plugin })
                }
            } header: {
                Text("설치됨")
            }

            Section {
                let available = plugins.notInstalled
                if !available.isEmpty {
                    ForEach(available) { entry in
                        CatalogRow(entry: entry, plugins: plugins, languages: languages) { openStore(entry.id) }
                    }
                }
                HStack {
                    switch plugins.catalogState {
                    case .loading:
                        ProgressView().controlSize(.small)
                        Text("목록을 불러오는 중…").foregroundStyle(.secondary)
                    case .failed(let message):
                        Image(systemName: "wifi.exclamationmark").foregroundStyle(.orange)
                        Text(verbatim: message).foregroundStyle(.secondary)
                    case .loaded where available.isEmpty:
                        Text("설치할 수 있는 플러그인을 모두 설치했습니다.").foregroundStyle(.secondary)
                    default:
                        EmptyView()
                    }
                    Spacer()
                    Button("목록 새로 고침") { Task { await plugins.refreshCatalog() } }
                        .disabled(plugins.catalogState == .loading)
                }
            } header: {
                Text("설치할 수 있는 플러그인")
            }

            Section {
                Toggle("플러그인 업데이트를 자동으로 내려받기", isOn: Bindable(plugins).autoUpdate)
                Button("플러그인 폴더 열기") {
                    try? FileManager.default.createDirectory(at: plugins.directory, withIntermediateDirectories: true)
                    NSWorkspace.shared.open(plugins.directory)
                }
            } footer: {
                Text("새 플러그인은 앱을 업데이트하지 않아도 여기에서 바로 설치할 수 있습니다. Magic Notch 개발자가 서명한 플러그인만 설치되고, 내려받은 업데이트는 다음 실행 때 적용됩니다. 플러그인 때문에 문제가 생기면 ⌥ 키를 누른 채 Magic Notch를 실행하세요. 플러그인 없이 시작합니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .task {
            if plugins.catalogState == .idle { await plugins.refreshCatalog() }
        }
        .confirmationDialog(
            Text("\(pendingRemoval?.info.name ?? "") 플러그인을 제거할까요?"),
            isPresented: Binding(get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } })
        ) {
            Button("제거", role: .destructive) {
                if let plugin = pendingRemoval { plugins.uninstall(plugin) }
                pendingRemoval = nil
            }
        } message: {
            Text("플러그인 설정은 남아 있어서 다시 설치하면 그대로 쓸 수 있습니다.")
        }
    }
}

/// 권한 이름
func pluginPermissionTitle(_ permission: String) -> String {
    switch permission {
    case "accessibility": String(localized: "손쉬운 사용")
    case "screenRecording": String(localized: "화면 기록")
    case "microphone": String(localized: "마이크")
    case "speech": String(localized: "음성 인식")
    case "camera": String(localized: "카메라")
    case "bluetooth": String(localized: "블루투스")
    case "automation": String(localized: "자동화")
    default: permission
    }
}

private struct PluginIcon: View {
    let symbol: String
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(Color.indigo.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct PermissionTags: View {
    let permissions: [String]
    var body: some View {
        if !permissions.isEmpty {
            Text(verbatim: String(localized: "필요한 권한: \(permissions.map(pluginPermissionTitle).formatted(.list(type: .and)))"))
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }
}

private struct InstalledPluginRow: View {
    let plugin: InstalledPlugin
    let plugins: PluginManager
    let update: PluginCatalog.Entry?
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PluginIcon(symbol: plugin.info.symbol)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(verbatim: plugin.info.name).font(.body.weight(.semibold))
                    Text(verbatim: plugin.info.version).font(.caption).foregroundStyle(.secondary)
                }
                Text(verbatim: plugin.info.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                PermissionTags(permissions: plugin.info.permissions)
                status
                if let error = plugins.installErrors[plugin.id] {
                    Text(verbatim: error).font(.caption).foregroundStyle(.red)
                }
                HStack(spacing: 10) {
                    if let update {
                        if plugins.busy.contains(plugin.id) {
                            ProgressView().controlSize(.small)
                        } else {
                            Button("\(update.version)(으)로 업데이트") { Task { await plugins.install(update, askForPermissions: true) } }
                        }
                    }
                    Button("제거", action: onRemove)
                }
                .controlSize(.small)
                .padding(.top, 2)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { plugin.state == .running || plugin.state == .needsRestart },
                set: { plugins.setEnabled(plugin, $0) }
            ))
            .toggleStyle(.switch)
            .labelsHidden()
            .disabled(plugins.safeMode)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var status: some View {
        switch plugin.state {
        case .failed(let message):
            Label { Text(verbatim: message) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                .font(.caption)
                .foregroundStyle(.orange)
        case .needsRestart:
            Label("다시 시작하면 새 버전이 적용됩니다", systemImage: "arrow.clockwise")
                .font(.caption)
                .foregroundStyle(.blue)
        case .running, .disabled:
            EmptyView()
        }
    }
}

private struct CatalogRow: View {
    let entry: PluginCatalog.Entry
    let plugins: PluginManager
    let languages: [String]
    let showDetails: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PluginIcon(symbol: entry.symbol)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(verbatim: entry.localizedName(preferred: languages)).font(.body.weight(.semibold))
                    Text(verbatim: entry.version).font(.caption).foregroundStyle(.secondary)
                }
                Text(verbatim: entry.localizedSummary(preferred: languages))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                PermissionTags(permissions: entry.permissions)
                if let error = plugins.installErrors[entry.id] {
                    Text(verbatim: error).font(.caption).foregroundStyle(.red)
                }
            }
            Spacer()
            Button("자세히", action: showDetails)
            if plugins.busy.contains(entry.id) {
                ProgressView().controlSize(.small)
            } else {
                Button("설치") { Task { await plugins.install(entry, askForPermissions: true) } }
            }
        }
        .padding(.vertical, 2)
    }
}
