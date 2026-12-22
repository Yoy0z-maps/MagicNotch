import AppKit
import MagicNotchCore
import SwiftUI
import UniformTypeIdentifiers

/// 설정 창 (AppKit 창에 SwiftUI 화면)
@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private var window: NSWindow?

    func show(services: AppServices) {
        if window == nil {
            let hosting = NSHostingController(rootView: SettingsView(services: services))
            // 창 크기는 창이 정하고 SwiftUI는 그 안에 맞춘다. 기본값(.standardBounds)이면 화면별 이상적인 높이를
            // 창 크기로 쓰려다가, 목록이 긴 화면(사운드·앱 배치)은 창보다 커져서 위아래가 잘렸다.
            hosting.sizingOptions = [.minSize]
            let window = NSWindow(contentViewController: hosting)
            window.title = String(localized: "Magic Notch 설정")
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.toolbarStyle = .unified
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 780, height: 580))
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, appearance, mediaHUD, clipboard, sound, layout, proximity, about
    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: String(localized: "일반")
        case .appearance: String(localized: "모양")
        case .mediaHUD: String(localized: "미디어·HUD")
        case .clipboard: String(localized: "클립보드")
        case .sound: String(localized: "사운드")
        case .layout: String(localized: "앱 배치")
        case .proximity: String(localized: "근접 감지")
        case .about: String(localized: "정보")
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .appearance: "paintpalette"
        case .mediaHUD: "play.square.stack"
        case .clipboard: "doc.on.clipboard"
        case .sound: "speaker.wave.2"
        case .layout: "rectangle.3.group"
        case .proximity: "iphone.radiowaves.left.and.right"
        case .about: "info.circle"
        }
    }

    /// MacMagic에서 가져온 항목
    var isMagic: Bool { [.sound, .layout, .proximity].contains(self) }
}

struct SettingsView: View {
    let services: AppServices
    @State private var pane: SettingsPane?

    init(services: AppServices, initialPane: SettingsPane = .general) {
        self.services = services
        _pane = State(initialValue: initialPane)
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $pane) {
                Section {
                    ForEach(SettingsPane.allCases.filter { !$0.isMagic && $0 != .about }) { row($0) }
                }
                if services.magic != nil {
                    Section("매직") {
                        ForEach(SettingsPane.allCases.filter(\.isMagic)) { row($0) }
                    }
                }
                Section {
                    row(.about)
                }
            }
            .navigationSplitViewColumnWidth(190)
        } detail: {
            detail
                .navigationTitle(pane?.title ?? "")
        }
        .frame(minWidth: 760, maxWidth: .infinity, minHeight: 540, maxHeight: .infinity)
    }

    private func row(_ pane: SettingsPane) -> some View {
        Label(pane.title, systemImage: pane.symbol).tag(pane)
    }

    @ViewBuilder
    private var detail: some View {
        switch pane ?? .general {
        case .general: GeneralSettings(settings: services.settings)
        case .appearance: AppearanceSettings(settings: services.settings)
        case .mediaHUD: MediaHUDSettings(settings: services.settings, media: services.media)
        case .clipboard: ClipboardSettings(settings: services.settings, clipboard: services.clipboard)
        case .sound:
            if let magic = services.magic {
                MagicPane(isOn: Bindable(services.settings).magicSoundsEnabled, magic: magic,
                          title: "이벤트 사운드 사용",
                          detail: "충전기 연결·해제, 배터리 20%·10%·완충, Thunderbolt·USB 연결, 화면·시스템 잠자기 때 소리를 냅니다.") {
                    SoundSettingsView(soundManager: magic.soundManager)
                }
            }
        case .layout:
            if let magic = services.magic {
                MagicPane(isOn: Bindable(services.settings).magicLayoutEnabled, magic: magic,
                          title: "앱 창 배치 사용",
                          detail: "박수 2번, iPhone 근접, 손 제스처로 정해 둔 앱들을 화면에 배치합니다. 켜면 메뉴 막대에 \"지금 앱 배치\"와 ⌃⌥⌘M(박수 감지 켜기/끄기)이 생깁니다.") {
                    MagicLayoutPane(trigger: magic.layoutTrigger, displayLayout: magic.displayLayout)
                }
            }
        case .proximity:
            if let magic = services.magic {
                MagicPane(isOn: Bindable(services.settings).magicLayoutEnabled, magic: magic,
                          title: "앱 창 배치 사용",
                          detail: "근접 감지는 앱 창 배치를 시작하는 방법 중 하나입니다. 앱 창 배치를 켜야 동작합니다.") {
                    MagicProximityPane(trigger: magic.layoutTrigger)
                }
            }
        case .about: AboutSettings(clipboard: services.clipboard, updates: services.updates)
        }
    }
}

// MARK: - MacMagic 화면 연결

/// 매직 설정 공통 틀: 위에 켜기 스위치, 꺼져 있으면 아래 설정은 흐리게
private struct MagicPane<Content: View>: View {
    @Binding var isOn: Bool
    let magic: MagicServices
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: $isOn) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.headline)
                        Text(detail).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .toggleStyle(.switch)
            }
            .padding(20)

            Divider()

            // MacMagic 화면은 스크롤 내용 높이를 최소 높이로 알려 와서, 그대로 두면 창보다 커지고
            // 위의 켜기 스위치가 창 밖으로 밀려난다. 최소 높이를 0으로 두어 남은 공간에 맞춘다.
            content
                .disabled(!isOn)
                .opacity(isOn ? 1 : 0.45)
                .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
                .clipped()
        }
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
    }
}

private struct MagicLayoutPane: View {
    @ObservedObject var trigger: LayoutTriggerManager
    @ObservedObject var displayLayout: DisplayLayoutManager

    var body: some View {
        LayoutSettingsView(displayLayout: displayLayout, profile: $trigger.profile, onTriggerTest: { trigger.trigger() })
    }
}

private struct MagicProximityPane: View {
    @ObservedObject var trigger: LayoutTriggerManager

    var body: some View {
        ProximitySettingsView(profile: $trigger.profile, monitor: trigger.proximityMonitor)
    }
}

// MARK: - 일반

private struct GeneralSettings: View {
    @Bindable var settings: AppSettings
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var launchError: String?

    var body: some View {
        Form {
            Section {
                Toggle("로그인 시 실행", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in
                        do {
                            try LaunchAtLogin.set(enabled)
                            launchError = nil
                        } catch {
                            launchError = String(localized: "설정하지 못했습니다: \(error.localizedDescription)")
                            launchAtLogin = LaunchAtLogin.isEnabled
                        }
                    }
                if let launchError {
                    Text(launchError).font(.caption).foregroundStyle(.red)
                }
            }

            Section("노치") {
                Toggle("마우스를 올리면 펼치기", isOn: $settings.hoverToExpand)
                LabeledContent("펼치기 지연") {
                    Slider(value: $settings.hoverDelay, in: 0...0.6, step: 0.05)
                    Text(Measurement(value: settings.hoverDelay, unit: UnitDuration.seconds),
                         format: .measurement(width: .narrow, numberFormatStyle: .number.precision(.fractionLength(2))))
                        .monospacedDigit().frame(width: 52)
                }
                .disabled(!settings.hoverToExpand)
            }

            Section {
                Toggle("복사하면 표시", isOn: $settings.showPeekOnCopy)
                Toggle("Wi‑Fi·VPN·오디오 장치가 바뀌면 표시", isOn: $settings.showConnectionPeeks)
            } header: {
                Text("노치 알림")
            } footer: {
                Text("노치 양옆에 잠깐 띄웠다가 사라집니다. 충전기 연결은 항상 표시합니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("단축키") {
                LabeledContent("클립보드 열기", value: "⇧⌘V")
                LabeledContent("박수 감지 켜기/끄기 (앱 창 배치를 켰을 때)", value: "⌃⌥⌘M")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - 모양

private struct AppearanceSettings: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    ForEach(NotchAppearance.allCases) { appearance in
                        AppearanceCard(appearance: appearance, isSelected: settings.appearance == appearance) {
                            settings.appearance = appearance
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            } header: {
                Text("스타일")
            } footer: {
                Text(settings.appearance == .glass
                     ? "펼친 노치가 뒤 화면이 비치는 유리로 보입니다. 접힌 노치와 복사·볼륨 같은 옆으로만 늘어나는 표시는 실제 노치와 이어지도록 검정으로 둡니다."
                     : "실제 노치와 같은 검정으로 그립니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Picker("크기", selection: $settings.sizePreset) {
                    ForEach(NotchSizePreset.allCases) { preset in
                        Text(preset.title).tag(preset)
                    }
                }
                .pickerStyle(.segmented)
                LabeledContent("펼친 크기", value: "\(Int(settings.sizePreset.expandedSize.width)) × \(Int(settings.sizePreset.expandedSize.height))")
                Picker("홈 화면", selection: $settings.homeLayout) {
                    Text("자동 (Small은 음악만)").tag(HomeLayout.auto)
                    Text("음악 + 상태 + 최근 복사").tag(HomeLayout.full)
                    Text("음악만").tag(HomeLayout.musicOnly)
                }
            } header: {
                Text("펼친 노치 크기")
            } footer: {
                Text("Max가 가장 큰 크기입니다. 음악만 보기에서는 앨범 아트와 재생 버튼을 크게 보여 주고, 최근 복사는 클립보드 탭에서 봅니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Toggle("노치 없는 화면에도 표시", isOn: $settings.showOnDisplaysWithoutNotch)
                Group {
                    LabeledContent("너비") {
                        Slider(value: $settings.islandWidth, in: 120...320, step: 2)
                        Text("\(Int(settings.islandWidth))").monospacedDigit().frame(width: 36)
                    }
                    LabeledContent("높이") {
                        Slider(value: $settings.islandHeight, in: 22...44, step: 1)
                        Text("\(Int(settings.islandHeight))").monospacedDigit().frame(width: 36)
                    }
                    LabeledContent("위쪽 여백") {
                        Slider(value: $settings.islandTopOffset, in: 0...30, step: 1)
                        Text("\(Int(settings.islandTopOffset))").monospacedDigit().frame(width: 36)
                    }
                }
                .disabled(!settings.showOnDisplaysWithoutNotch)
            } header: {
                Text("다이내믹 아일랜드")
            } footer: {
                Text("노치가 없는 외장 모니터 등에서는 크기와 위치를 조절할 수 있는 아일랜드 모양으로 표시합니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

private struct AppearanceCard: View {
    let appearance: NotchAppearance
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack(alignment: .top) {
                    LinearGradient(colors: [.blue.opacity(0.7), .purple.opacity(0.6), .orange.opacity(0.5)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    preview
                        .frame(width: 130, height: 54)
                }
                .frame(width: 170, height: 78)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(isSelected ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: isSelected ? 3 : 1)
                )
                Text(appearance.title)
                    .font(.callout.weight(isSelected ? .semibold : .regular))
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var preview: some View {
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: 14, bottomTrailingRadius: 14, style: .continuous)
        switch appearance {
        case .black:
            shape.fill(.black)
        case .glass:
            shape.fill(.black.opacity(0.18))
                .glassEffect(.regular.tint(.black.opacity(0.35)), in: shape)
        }
    }
}

// MARK: - 미디어·HUD

private struct MediaHUDSettings: View {
    @Bindable var settings: AppSettings
    let media: NowPlayingService
    @State private var trusted = PasteSimulator.isTrusted

    var body: some View {
        Form {
            Section {
                Toggle("재생 중인 음악 보여주기", isOn: $settings.mediaEnabled)
                Toggle("접힌 노치 양옆에 앨범 아트·이퀄라이저", isOn: $settings.showLiveActivity)
                    .disabled(!settings.mediaEnabled)
                if media.needsAutomationPermission {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        Text("앨범 아트와 재생 제어에는 자동화 권한이 필요합니다")
                        Spacer()
                        Button("설정 열기") { NowPlayingService.openAutomationSettings() }
                    }
                    .font(.callout)
                }
            } header: {
                Text("미디어")
            } footer: {
                Text("지금은 Music과 Spotify를 지원합니다. macOS 15.4부터 다른 앱의 재생 정보를 읽는 방법이 막혀 브라우저 등은 아직 표시할 수 없습니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Toggle("볼륨·밝기를 노치에 표시", isOn: $settings.hudEnabled)
                Toggle("시스템 HUD 대신 쓰기", isOn: $settings.replaceSystemHUD)
                    .disabled(!settings.hudEnabled)
                if settings.hudEnabled && settings.replaceSystemHUD {
                    HStack {
                        Image(systemName: trusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(trusted ? .green : .orange)
                        Text(trusted ? "손쉬운 사용 권한 있음" : "볼륨·밝기 키를 가로채려면 손쉬운 사용 권한이 필요합니다")
                        Spacer()
                        if !trusted {
                            Button("권한 요청") {
                                PasteSimulator.requestTrust()
                                PasteSimulator.openAccessibilitySettings()
                            }
                        }
                    }
                    .font(.callout)
                }
            } header: {
                Text(verbatim: "HUD")
            } footer: {
                Text("시스템 HUD 대신 쓰기를 끄면 화면 가운데의 기본 HUD도 같이 뜹니다. ⌥⇧를 누른 채 조절하면 1/4칸씩 움직입니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in
            trusted = PasteSimulator.isTrusted
        }
    }
}

// MARK: - 클립보드

private struct ClipboardSettings: View {
    @Bindable var settings: AppSettings
    let clipboard: ClipboardService
    @State private var trusted = PasteSimulator.isTrusted
    @State private var confirmClear = false

    var body: some View {
        Form {
            Section("기록") {
                Stepper("최대 \(settings.historyLimit)개 (고정·즐겨찾기 제외)", value: $settings.historyLimit, in: 50...5000, step: 50)
                Stepper("항목 하나 최대 \(settings.maxItemMegabytes)MB", value: $settings.maxItemMegabytes, in: 1...200)
                Toggle("이미지 속 글자 인식(OCR)해서 검색에 포함", isOn: $settings.ocrEnabled)
            }

            Section {
                Toggle("항목을 고르면 바로 붙여넣기", isOn: $settings.pasteOnSelect)
                HStack {
                    Image(systemName: trusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(trusted ? .green : .orange)
                    Text(trusted ? "손쉬운 사용 권한 있음" : "바로 붙여넣으려면 손쉬운 사용 권한이 필요합니다")
                    Spacer()
                    if !trusted {
                        Button("권한 요청") {
                            PasteSimulator.requestTrust()
                            PasteSimulator.openAccessibilitySettings()
                        }
                    }
                }
                .font(.callout)
            } header: {
                Text("붙여넣기")
            } footer: {
                Text("권한이 없으면 클립보드에 올리기만 하고, ⌘V는 직접 누르면 됩니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("건너뛰기") {
                Toggle("비밀번호 관리자·숨김 표시된 항목", isOn: $settings.skipConcealed)
                Toggle("임시·자동 생성 항목", isOn: $settings.skipTransient)
                Toggle("API 키·토큰·개인 키로 보이는 글자", isOn: $settings.detectSecrets)
            }

            Section {
                ForEach(settings.excludedBundleIDs, id: \.self) { bundleID in
                    HStack {
                        if let icon = AppIconCache.icon(forBundleID: bundleID) {
                            Image(nsImage: icon).resizable().frame(width: 18, height: 18)
                        }
                        Text(appName(bundleID))
                        Text(bundleID).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            settings.excludedBundleIDs.removeAll { $0 == bundleID }
                        } label: {
                            Image(systemName: "minus.circle.fill").foregroundStyle(.red)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button("앱 추가…", action: addExcludedApp)
            } header: {
                Text("제외한 앱")
            } footer: {
                Text("이 앱들에서 복사한 내용은 기록하지 않습니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Button("고정·즐겨찾기 빼고 모두 지우기") { clipboard.clearUnprotected() }
                Button("전부 지우기…", role: .destructive) { confirmClear = true }
            }
        }
        .formStyle(.grouped)
        .onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in
            trusted = PasteSimulator.isTrusted
        }
        .confirmationDialog("클립보드 기록을 전부 지울까요?", isPresented: $confirmClear) {
            Button("전부 지우기", role: .destructive) { clipboard.wipeEverything() }
        } message: {
            Text("고정·즐겨찾기·태그·인식한 글자까지 모두 지워지고 되돌릴 수 없습니다.")
        }
    }

    private func appName(_ bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    private func addExcludedApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(filePath: "/Applications")
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier, !settings.excludedBundleIDs.contains(id) {
                settings.excludedBundleIDs.append(id)
            }
        }
    }
}

// MARK: - 정보

/// 자동 업데이트 설정 (Sparkle)
private struct UpdateSection: View {
    @Bindable var updates: UpdateController

    var body: some View {
        Section {
            Toggle("자동으로 업데이트 확인", isOn: $updates.automaticallyChecks)
            Toggle("업데이트를 자동으로 내려받아 설치", isOn: $updates.automaticallyDownloads)
                .disabled(!updates.automaticallyChecks)
            LabeledContent("마지막 확인") {
                if let date = updates.lastCheckDate {
                    Text(date, format: .relative(presentation: .named))
                } else {
                    Text("아직 없음")
                }
            }
            HStack {
                if let version = updates.pendingVersion {
                    Label("새 버전 \(version)", systemImage: "arrow.down.circle.fill")
                        .foregroundStyle(.blue)
                }
                Spacer()
                Button("지금 확인") { updates.checkForUpdates(nil) }
                    .disabled(!updates.canCheckForUpdates)
            }
        } header: {
            Text("업데이트")
        } footer: {
            Text("하루에 한 번 GitHub에서 새 버전을 확인합니다. 내려받은 업데이트는 서명을 확인한 뒤에만 설치합니다.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct AboutSettings: View {
    let clipboard: ClipboardService
    let updates: UpdateController?

    var body: some View {
        Form {
            Section("Magic Notch") {
                LabeledContent("버전", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? String(localized: "개발 빌드"))
                LabeledContent("클립보드 단축키", value: "⇧⌘V")
            }
            if let updates {
                UpdateSection(updates: updates)
            }
            Section {
                LabeledContent("위치") {
                    Text(clipboard.dataDirectory.path(percentEncoded: false))
                        .textSelection(.enabled)
                        .font(.caption)
                }
                LabeledContent("암호화", value: "AES-256-GCM")
                LabeledContent("키 보관", value: keyStorageText)
                Button("Finder에서 열기") {
                    NSWorkspace.shared.open(clipboard.dataDirectory)
                }
            } header: {
                Text("저장소")
            } footer: {
                Text("기록은 이 Mac 전용 키로 암호화됩니다. 다른 Mac으로 파일을 옮기면 열 수 없습니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var keyStorageText: String {
        switch clipboard.keyStorage {
        case .dataProtectionKeychain: String(localized: "키체인 (이 기기 전용)")
        case .legacyKeychain: String(localized: "로그인 키체인")
        case .memory: String(localized: "메모리 (저장 안 함)")
        case nil: String(localized: "사용 못 함")
        }
    }
}
