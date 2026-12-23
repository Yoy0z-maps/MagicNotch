import AppKit
import MemoCore
import SwiftUI
import UniformTypeIdentifiers

struct MemoSettingsView: View {
    @Bindable var settings: MemoSettings
    let store: MemoStore
    let panelModel: MemoPanelModel
    let openShortcuts: () -> Void
    @State private var confirmingClear = false

    var body: some View {
        Form {
            Section {
                Toggle(L("단축키로 메모 열기"), isOn: $settings.hotKeyEnabled)
                if settings.hotKeyEnabled {
                    LabeledContent(L("단축키")) {
                        HStack {
                            Text(verbatim: panelModel.shortcutText ?? L("없음"))
                                .foregroundStyle(panelModel.shortcutText == nil ? .secondary : .primary)
                            Button(L("바꾸기…"), action: openShortcuts)
                        }
                    }
                }
                Toggle(L("저장하면 노치 닫기"), isOn: $settings.closeAfterSaving)
            }

            Section {
                Toggle(L("받아쓰기 버튼 보이기"), isOn: $settings.dictationEnabled)
                Picker(L("받아쓰기 언어"), selection: $settings.dictationLocale) {
                    Text(L("Mac 언어 설정 따르기")).tag("")
                    ForEach(MemoDictation.choices, id: \.self) { identifier in
                        Text(verbatim: Locale.current.localizedString(forIdentifier: identifier) ?? identifier).tag(identifier)
                    }
                }
                .disabled(!settings.dictationEnabled)
            } header: {
                Text(L("받아쓰기"))
            } footer: {
                Text(L("입력칸의 마이크 버튼을 누르고 말하면 글로 적힙니다. 말한 내용은 Mac 안에서 글로 바꾸며, 음성은 저장하거나 보내지 않습니다. 언어마다 처음 한 번 Apple의 받아쓰기 모델을 내려받습니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                LabeledContent(L("저장된 메모"), value: L("\(store.memos.count)개"))
                HStack {
                    Button(L("텍스트 파일로 내보내기…"), action: export)
                        .disabled(store.memos.isEmpty)
                    Spacer()
                    Button(L("모두 지우기…"), role: .destructive) { confirmingClear = true }
                        .disabled(store.memos.isEmpty)
                }
            } header: {
                Text(L("메모"))
            } footer: {
                Text(L("메모는 이 Mac에만 저장되며 다른 곳으로 보내지 않습니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .confirmationDialog(L("메모를 모두 지울까요?"), isPresented: $confirmingClear) {
                Button(L("모두 지우기"), role: .destructive) { store.removeAll() }
            } message: {
                Text(L("지운 메모는 되돌릴 수 없습니다."))
            }

            Section(L("사용법")) {
                Label(L("노치를 펼치고 핀 왼쪽의 메모 버튼을 누르거나, 메모 단축키(처음에는 ⌃⌥N)를 누릅니다."), systemImage: "1.circle")
                Label(L("글을 적거나 마이크 버튼을 누르고 말한 뒤, Return을 누르면 저장됩니다."), systemImage: "2.circle")
                Label(L("메모에 마우스를 올리면 복사·고치기·지우기 버튼이 보입니다. 두 번 클릭해도 고칠 수 있습니다."), systemImage: "3.circle")
            }
        }
        .formStyle(.grouped)
    }

    private func export() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = L("메모") + ".txt"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let text = store.exportText { $0.formatted(date: .abbreviated, time: .shortened) }
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSSound.beep()
        }
    }
}
