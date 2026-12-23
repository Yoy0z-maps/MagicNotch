import AppKit
import KeepAwakeCore
import SwiftUI
import UniformTypeIdentifiers

struct KeepAwakeSettingsView: View {
    @Bindable var settings: KeepAwakeSettings

    var body: some View {
        Form {
            Section {
                Picker(L("노치 버튼으로 켤 때"), selection: $settings.defaultMinutes) {
                    ForEach(KeepAwakeRules.presetMinutes, id: \.self) { Text(verbatim: keepAwakeDurationTitle($0)).tag($0) }
                }
                Toggle(L("화면은 꺼져도 됨"), isOn: $settings.allowDisplaySleep)
            } header: {
                Text(L("기본"))
            } footer: {
                Text(L("화면은 꺼져도 됨을 켜면 화면은 평소처럼 꺼지고 Mac만 잠들지 않습니다(다운로드, 음악 재생 등). 덮개를 닫거나 직접 잠자기를 고르면 평소처럼 잠듭니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Toggle(L("앱 조건 사용"), isOn: $settings.triggersEnabled)
                ForEach($settings.triggers) { $trigger in
                    HStack(spacing: 10) {
                        AppIcon(bundleID: trigger.bundleID)
                        Text(verbatim: trigger.name)
                        Spacer()
                        Picker("", selection: $trigger.frontmostOnly) {
                            Text(L("실행 중일 때")).tag(false)
                            Text(L("앞에 있을 때만")).tag(true)
                        }
                        .labelsHidden()
                        .fixedSize()
                        Button { settings.triggers.removeAll { $0.id == trigger.id } } label: {
                            Image(systemName: "minus.circle.fill")
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(.secondary)
                        .help(L("빼기"))
                    }
                    .disabled(!settings.triggersEnabled)
                }
                HStack {
                    Menu(L("실행 중인 앱에서 추가")) {
                        ForEach(runningApps, id: \.bundleID) { app in
                            Button(app.name) { add(bundleID: app.bundleID, name: app.name) }
                        }
                    }
                    .fixedSize()
                    Button(L("앱 고르기…"), action: chooseApps)
                    Spacer()
                }
            } header: {
                Text(L("앱 조건"))
            } footer: {
                Text(L("목록의 앱이 실행 중이면(또는 맨 앞에 있으면) 잠들지 않습니다. 앱을 끝내면 다시 평소대로 잠듭니다. 예: 발표 중인 Keynote, 회의 중인 Zoom."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Toggle(L("앱 조건은 전원에 연결돼 있을 때만"), isOn: $settings.triggersNeedPower)
                Picker(L("배터리가 이만큼 남으면 끄기"), selection: $settings.batteryFloor) {
                    Text(L("끄지 않음")).tag(0)
                    ForEach([5, 10, 15, 20, 30, 50], id: \.self) { Text(verbatim: "\($0)%").tag($0) }
                }
            } header: {
                Text(L("배터리"))
            } footer: {
                Text(L("배터리로 쓰는 중 정한 값 이하로 내려가면 잠자기 방지를 끄고 노치에 알립니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("표시")) {
                Picker(L("접힌 노치 옆에 표시"), selection: $settings.liveMode) {
                    Text(L("시간을 정했을 때만 (남은 시간)")).tag(KeepAwakeLiveMode.timed)
                    Text(L("켜져 있으면 항상")).tag(KeepAwakeLiveMode.always)
                    Text(L("표시 안 함")).tag(KeepAwakeLiveMode.off)
                }
            }

            Section(L("사용법")) {
                Label(L("노치를 펼치고 위쪽 막대의 커피 잔 버튼을 누릅니다. 메뉴 막대의 마법봉을 오른쪽 클릭해 켤 수도 있습니다."), systemImage: "1.circle")
                Label(L("큰 버튼은 기본 시간으로 켜고 끕니다. 아래 시간을 누르면 그 시간 동안 켜집니다."), systemImage: "2.circle")
                Label(L("노치 화면 오른쪽에서 앱 조건을 바로 더하고 빼거나, 조건을 눌러 실행 중일 때와 앞에 있을 때만을 바꿀 수 있습니다."), systemImage: "3.circle")
                Label(L("시간이 지나거나 끄면 Mac이 다시 평소대로 잠듭니다."), systemImage: "4.circle")
            }
        }
        .formStyle(.grouped)
    }

    private var runningApps: [(bundleID: String, name: String)] {
        let existing = Set(settings.triggers.map(\.bundleID))
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in app.bundleIdentifier.map { ($0, app.localizedName ?? $0) } }
            .filter { !existing.contains($0.0) && $0.0 != Bundle.main.bundleIdentifier }
            .sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }
            .map { (bundleID: $0.0, name: $0.1) }
    }

    private func add(bundleID: String, name: String) {
        guard !settings.triggers.contains(where: { $0.bundleID == bundleID }) else { return }
        settings.triggers.append(AppTrigger(bundleID: bundleID, name: name))
    }

    private func chooseApps() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(filePath: "/Applications", directoryHint: .isDirectory)
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            guard let bundleID = Bundle(url: url)?.bundleIdentifier else { continue }
            add(bundleID: bundleID, name: FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: ""))
        }
    }
}

/// 번들 ID로 찾은 앱 아이콘
struct AppIcon: View {
    let bundleID: String
    var size: CGFloat = 20

    var body: some View {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: size, height: size)
        } else {
            Image(systemName: "app.dashed").frame(width: size, height: size).foregroundStyle(.secondary)
        }
    }
}
