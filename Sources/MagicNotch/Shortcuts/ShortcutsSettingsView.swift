import AppKit
import Carbon.HIToolbox
import MagicNotchKit
import SwiftUI

/// 설정 → 단축키
struct ShortcutsSettings: View {
    let center: ShortcutCenter
    let plugins: PluginManager

    var body: some View {
        Form {
            if center.problems.values.contains(where: \.isConflict) {
                Section {
                    Label("겹치는 단축키가 있습니다. 아래에서 다른 조합을 고르거나, macOS 쪽 단축키를 바꾸세요.",
                          systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            }
            Section {
                ForEach(rows(for: .app)) { ShortcutRow(item: $0, center: center) }
            } header: {
                Text(verbatim: "Magic Notch")
            } footer: {
                Text("단축키를 누른 뒤 새 조합을 누르세요. ⌫를 누르면 끄고, esc를 누르면 그대로 둡니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(pluginGroups, id: \.self) { pluginID in
                Section(pluginName(pluginID)) {
                    ForEach(rows(for: .plugin(pluginID))) { ShortcutRow(item: $0, center: center) }
                }
            }
            Section {
                Button("macOS 키보드 단축키 열기") { SystemShortcuts.openKeyboardShortcuts() }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("단축키가 동작하지 않으면 다른 앱이 같은 조합을 쓰고 있을 수 있습니다. 그 앱의 설정에서 바꾸거나, 여기서 다른 조합을 고르세요.")
                    Text("플러그인을 켜면 그 플러그인의 단축키가 여기에 나타납니다. 캡처와 창 정렬은 각 플러그인 설정에서 단축키를 끄면 여기서도 사라집니다.")
                }
                .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        // macOS 단축키는 시스템 설정에서 바뀔 수 있으므로, 이 화면을 보는 동안 2초마다 다시 확인한다
        .task {
            while !Task.isCancelled {
                center.refreshProblems()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private func rows(for group: ShortcutCenter.Group) -> [ShortcutCenter.Item] {
        center.items.filter { $0.group == group }
    }

    private var pluginGroups: [String] {
        var seen: [String] = []
        for item in center.items {
            if case .plugin(let id) = item.group, !seen.contains(id) { seen.append(id) }
        }
        return seen
    }

    private func pluginName(_ id: String) -> String {
        plugins.installed.first { $0.id == id }?.info.name ?? id
    }
}

/// 단축키 한 줄: 이름 · 조합 버튼 · 처음대로
private struct ShortcutRow: View {
    let item: ShortcutCenter.Item
    let center: ShortcutCenter
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.title)
                Spacer()
                ShortcutRecorder(id: item.id, center: center, message: $message)
                Button {
                    center.reset(item.id)
                    message = nil
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .help("처음 단축키로")
                .disabled(center.isDefault(item.id))
                .opacity(center.isDefault(item.id) ? 0.3 : 1)
            }
            if let message {
                Text(message).font(.caption).foregroundStyle(.red)
            } else if let problem = center.problems[item.id] {
                ProblemView(problem: problem)
            }
        }
    }
}

private struct ProblemView: View {
    let problem: ShortcutCenter.Problem

    var body: some View {
        switch problem {
        case .system(let shortcut):
            VStack(alignment: .leading, spacing: 4) {
                Text(systemText(shortcut))
                    .font(.caption).foregroundStyle(.orange)
                Button("시스템 단축키 바꾸기…") { SystemShortcuts.openKeyboardShortcuts() }
                    .controlSize(.small)
            }
        case .anotherApp:
            Text("다른 앱이 이 조합을 쓰고 있어 그 앱이 먼저 받을 수 있습니다. 그 앱의 설정에서 바꾸거나 다른 조합을 고르세요.")
                .font(.caption).foregroundStyle(.orange)
        case .insideApp(let other):
            Text("'\(other)' 단축키와 겹쳐서 이 단축키는 꺼 두었습니다. 둘 중 하나를 바꾸세요.")
                .font(.caption).foregroundStyle(.orange)
        case .notRegistered:
            Text("단축키를 등록하지 못했습니다. 다른 조합을 골라 보세요.")
                .font(.caption).foregroundStyle(.orange)
        case .commonAppShortcut:
            Text("모든 앱에서 그 앱의 같은 단축키 대신 이 기능이 실행됩니다.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func systemText(_ shortcut: SystemShortcut) -> String {
        if let category = shortcut.category {
            return String(localized: "macOS의 '\(shortcut.name)' 단축키(\(category) 분류)와 겹쳐서 macOS가 먼저 받습니다. 시스템 설정 → 키보드 → 키보드 단축키… → \(category)에서 그 항목을 끄거나 바꾸세요.")
        }
        return String(localized: "macOS의 '\(shortcut.name)' 단축키와 겹쳐서 macOS가 먼저 받습니다. 시스템 설정 → 키보드 → 키보드 단축키…에서 그 항목을 끄거나 바꾸세요.")
    }
}

/// 누르면 다음에 누르는 키 조합을 기록한다
private struct ShortcutRecorder: View {
    let id: String
    let center: ShortcutCenter
    @Binding var message: String?
    @State private var recording = false
    @State private var held = 0
    @State private var monitor: Any?

    var body: some View {
        Button(action: toggle) {
            Text(label)
                .monospacedDigit()
                .frame(minWidth: 110)
                .foregroundStyle(recording ? Color.accentColor : (center.combo(for: id) == nil ? .secondary : .primary))
        }
        .buttonStyle(.bordered)
        .help(recording ? "새 조합을 누르세요. ⌫ 끄기, esc 취소" : "눌러서 바꾸기")
        .onDisappear(perform: stop)
    }

    private var label: String {
        if recording {
            return held == 0 ? String(localized: "키를 누르세요…") : KeyCombo.modifierSymbols(held) + "…"
        }
        return center.combo(for: id)?.displayString ?? String(localized: "없음")
    }

    private func toggle() {
        recording ? stop() : start()
    }

    private func start() {
        message = nil
        center.beginRecording()
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            handle(event)
            return nil   // 누른 키가 다른 곳으로 가지 않게
        }
    }

    private func handle(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        if event.type == .flagsChanged {
            held = KeyCombo(keyCode: 0, flags: flags).modifiers
            return
        }
        let code = Int(event.keyCode)
        if flags.isEmpty, code == kVK_Escape {
            stop()
            return
        }
        if flags.isEmpty, code == kVK_Delete || code == kVK_ForwardDelete {
            center.set(nil, for: id)
            stop()
            return
        }
        let combo = KeyCombo(keyCode: code, flags: flags)
        if let problem = center.validate(combo, for: id) {
            message = problem
            NSSound.beep()
            return
        }
        message = nil
        center.set(combo, for: id)
        stop()
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        held = 0
        if recording {
            recording = false
            center.endRecording()
        }
    }
}

/// 플러그인 설정 화면 아래: 그 플러그인의 단축키와 바꾸는 곳 (단축키가 있는 플러그인만)
struct PluginShortcutBar: View {
    let center: ShortcutCenter
    let pluginID: String
    let open: () -> Void

    var body: some View {
        let items = center.items.filter { $0.group == .plugin(pluginID) }
        if !items.isEmpty {
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: 8) {
                    Image(systemName: "keyboard").foregroundStyle(.secondary)
                    Text(summary(items))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if items.contains(where: { center.problems[$0.id]?.isConflict == true }) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                            .help(String(localized: "겹치는 단축키가 있습니다"))
                    }
                    Spacer()
                    Button(String(localized: "단축키 설정…"), action: open)
                }
                .font(.callout)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            }
            .background(.bar)
        }
    }

    private func summary(_ items: [ShortcutCenter.Item]) -> String {
        if items.count <= 2 {
            return items.map { item in
                "\(item.title) \(center.combo(for: item.id)?.displayString ?? String(localized: "없음"))"
            }.joined(separator: " · ")
        }
        return String(localized: "단축키 \(items.count)개")
    }
}
