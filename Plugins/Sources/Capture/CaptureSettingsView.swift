import AppKit
import MagicNotchKit
import SwiftUI

struct CaptureSettingsView: View {
    @Bindable var settings: CaptureSettings
    let plugin: CapturePlugin
    let host: any PluginHost
    @State private var screenPermission = ScreenGrabber.hasPermission
    @State private var accessibility = AXIsProcessTrusted()

    var body: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: screenPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(screenPermission ? .green : .orange)
                    Text(screenPermission ? L("화면 기록 권한 있음") : L("캡처하려면 화면 기록 권한이 필요합니다"))
                    Spacer()
                    if !screenPermission {
                        Button(L("권한 요청")) { ScreenGrabber.requestPermission() }
                    }
                }
                if !screenPermission {
                    Text(L("시스템 설정 → 개인정보 보호 및 보안 → 화면 및 시스템 오디오 녹음에서 Magic Notch를 켠 뒤 앱을 다시 시작하세요."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Section {
                Toggle(L("키보드 단축키 사용"), isOn: $settings.shortcutsEnabled)
                ForEach(CapturePlugin.Action.allCases, id: \.self) { action in
                    HStack(spacing: 10) {
                        Image(systemName: action.symbol).foregroundStyle(.secondary).frame(width: 18)
                        Text(action.title)
                        Spacer()
                        // 맡겨 둔 단축키는 지금 조합(끈 경우 "없음"), 아니면 처음 조합을 흐리게
                        Text(verbatim: plugin.shortcuts.isRegistered(action.shortcutID)
                             ? (plugin.shortcuts.display(action.shortcutID) ?? L("없음"))
                             : action.defaultCombo.displayString)
                            .font(.callout.monospaced())
                            .foregroundStyle(settings.shortcutsEnabled ? .primary : .tertiary)
                        Button {
                            plugin.perform(action)
                        } label: {
                            Image(systemName: "play.fill")
                        }
                        .buttonStyle(.borderless)
                        .help(L("지금 해 보기"))
                    }
                }
            } header: {
                Text(L("단축키"))
            }

            Section {
                Toggle(L("저장 폴더에 자동으로 저장"), isOn: $settings.autoSave)
                HStack {
                    Image(systemName: "folder").foregroundStyle(.secondary)
                    Text(verbatim: (settings.saveFolderPath as NSString).abbreviatingWithTildeInPath)
                        .lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button(L("변경…"), action: chooseFolder)
                    Button(L("열기")) {
                        try? CaptureFiles.prepare(folder: settings.saveFolder)
                        NSWorkspace.shared.open(settings.saveFolder)
                    }
                }
                Picker(L("이미지 형식"), selection: $settings.imageFormat) {
                    Text(verbatim: "PNG").tag(CaptureSettings.ImageFormat.png)
                    Text(verbatim: "JPEG").tag(CaptureSettings.ImageFormat.jpeg)
                }
                Toggle(L("클립보드에 복사"), isOn: $settings.autoCopy)
                Toggle(L("빠른 미리보기 띄우기"), isOn: $settings.showQuickAccess)
                Toggle(L("캡처하자마자 편집기 열기"), isOn: $settings.openEditor)
                Toggle(L("셔터 소리"), isOn: $settings.playSound)
                Toggle(L("창 캡처에 그림자 넣기"), isOn: $settings.windowShadow)
            } header: {
                Text(L("캡처한 뒤"))
            } footer: {
                Text(L("자동 저장을 끄면 빠른 미리보기의 \"저장\"을 누를 때만 저장 폴더에 저장합니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Picker(L("형식"), selection: $settings.recordingFormat) {
                    Text(verbatim: "MP4").tag(CaptureSettings.RecordingFormat.mp4)
                    Text(verbatim: "GIF").tag(CaptureSettings.RecordingFormat.gif)
                }
                Picker(L("초당 프레임"), selection: $settings.recordingFPS) {
                    Text(verbatim: "15").tag(15)
                    Text(verbatim: "30").tag(30)
                    Text(verbatim: "60").tag(60)
                }
                Toggle(L("시스템 소리 녹음"), isOn: $settings.recordSystemAudio)
                Toggle(L("마이크 녹음"), isOn: $settings.recordMicrophone)
                Toggle(L("웹캠 함께 녹화"), isOn: $settings.recordWebcam)
                Toggle(L("마우스 포인터 보이기"), isOn: $settings.showCursor)
                Toggle(L("클릭 표시"), isOn: $settings.showClicks)
                Toggle(L("키 입력 표시"), isOn: $settings.showKeystrokes)
                if settings.showKeystrokes, !accessibility {
                    Label(L("키 입력을 보여 주려면 손쉬운 사용 권한이 필요합니다"), systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundStyle(.orange)
                }
                Toggle(L("시작 전 3초 카운트다운"), isOn: $settings.countdown)
            } header: {
                Text(L("화면 녹화"))
            } footer: {
                Text(L("녹화 중에는 메뉴 막대의 빨간 타이머를 클릭하거나 ⌥⇧7을 다시 누르면 마칩니다. ⌥를 누른 채 클릭하면 녹화를 버립니다. 녹화를 마친 뒤 빠른 미리보기에서 앞뒤를 잘라 내거나 GIF로 바꿀 수 있습니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Text(L("스크롤 캡처: 영역을 고른 뒤 천천히 아래로 스크롤하면 이어 붙입니다. 손쉬운 사용 권한이 있으면 자동으로 스크롤할 수도 있습니다."))
                Text(L("편집기: 화살표·선·사각형·타원·글자·번호·형광펜·흐리게·가리기, 배경(여백·그라디언트·그림자)을 넣을 수 있습니다."))
                Text(L("고정: 빠른 미리보기에서 \"고정\"을 누르면 화면 위에 떠 있습니다. 스크롤로 확대·축소, 두 번 클릭하면 닫힙니다."))
            } header: {
                Text(L("도움말"))
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in
            screenPermission = ScreenGrabber.hasPermission
            accessibility = AXIsProcessTrusted()
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = L("선택")
        panel.directoryURL = settings.saveFolder
        NSApp.activate()
        if panel.runModal() == .OK, let url = panel.url {
            settings.saveFolderPath = url.path
        }
    }
}
