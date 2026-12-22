import AppKit
import Carbon.HIToolbox
import MagicNotchKit
import Observation
import SwiftUI

/// 매직 설정 (UserDefaults 키는 앱에 있던 때와 같다)
@MainActor
@Observable
final class MagicSettings {
    var soundsEnabled: Bool { didSet { save(soundsEnabled, "magicSoundsEnabled") } }
    var layoutEnabled: Bool { didSet { save(layoutEnabled, "magicLayoutEnabled") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["magicSoundsEnabled": false, "magicLayoutEnabled": false])
        soundsEnabled = defaults.bool(forKey: "magicSoundsEnabled")
        layoutEnabled = defaults.bool(forKey: "magicLayoutEnabled")
    }

    private func save(_ value: Bool, _ key: String) {
        defaults.set(value, forKey: key)
        onChange?()
    }
}

/// 매직 플러그인 (예전 MacMagic): 박수·iPhone 근접·손 제스처로 앱 창 배치, 전원·기기 이벤트 사운드
@objc(MagicPlugin)
final class MagicPlugin: NSObject, MagicNotchPlugin {
    private let host: any PluginHost
    private let settings = MagicSettings()
    private let magic: MagicServices
    private var clapHotKey: HotKey?
    private var running = false

    init(host: any PluginHost) {
        self.host = host
        magic = MagicServices(settings: settings)
        super.init()
        magic.onLayoutActiveChange = { [weak self] active in
            self?.updateLayoutControls(active: active)
        }
        magic.layoutTrigger.onTriggered = { [weak self] source in
            self?.host.showPeek(symbol: "wand.and.stars", tint: .purple, text: source ?? L("앱 배치"))
        }
    }

    func start() {
        running = true
        magic.start()
        updateLayoutControls(active: magic.layoutActive)
    }

    func stop() {
        running = false
        magic.stop()
        clapHotKey = nil
    }

    var settingsPanes: [PluginSettingsPane] {
        [
            PluginSettingsPane(id: "magic.sound", title: L("사운드"), symbol: "speaker.wave.2") { [settings, magic] in
                AnyView(MagicPane(isOn: Bindable(settings).soundsEnabled,
                                  title: L("이벤트 사운드 사용"),
                                  detail: L("충전기 연결·해제, 배터리 20%·10%·완충, Thunderbolt·USB 연결, 화면·시스템 잠자기 때 소리를 냅니다.")) {
                    SoundSettingsView(soundManager: magic.soundManager)
                })
            },
            PluginSettingsPane(id: "magic.layout", title: L("앱 배치"), symbol: "rectangle.3.group") { [settings, magic] in
                AnyView(MagicPane(isOn: Bindable(settings).layoutEnabled,
                                  title: L("앱 창 배치 사용"),
                                  detail: L("박수 2번, iPhone 근접, 손 제스처로 정해 둔 앱들을 화면에 배치합니다. 켜면 메뉴 막대에 \"지금 앱 배치\"와 ⌃⌥⌘M(박수 감지 켜기/끄기)이 생깁니다.")) {
                    MagicLayoutPane(trigger: magic.layoutTrigger, displayLayout: magic.displayLayout)
                })
            },
            PluginSettingsPane(id: "magic.proximity", title: L("근접 감지"), symbol: "iphone.radiowaves.left.and.right") { [settings, magic] in
                AnyView(MagicPane(isOn: Bindable(settings).layoutEnabled,
                                  title: L("앱 창 배치 사용"),
                                  detail: L("근접 감지는 앱 창 배치를 시작하는 방법 중 하나입니다. 앱 창 배치를 켜야 동작합니다.")) {
                    MagicProximityPane(trigger: magic.layoutTrigger)
                })
            },
        ]
    }

    func menuItems() -> [NSMenuItem] {
        guard magic.layoutActive else { return [] }
        let run = NSMenuItem(title: L("지금 앱 배치"), action: #selector(runLayout), keyEquivalent: "")
        run.target = self
        run.image = NSImage(systemSymbolName: "rectangle.3.group", accessibilityDescription: nil)
        let clap = NSMenuItem(title: L("박수 감지"), action: #selector(toggleClap), keyEquivalent: "m")
        clap.keyEquivalentModifierMask = [.control, .option, .command]
        clap.target = self
        clap.state = magic.layoutTrigger.isListening ? .on : .off
        return [run, clap]
    }

    @objc private func runLayout() { magic.layoutTrigger.trigger() }
    @objc private func toggleClap() { toggleClapListening() }

    private func toggleClapListening() {
        let trigger = magic.layoutTrigger
        trigger.toggleListening()
        host.showPeek(symbol: trigger.isListening ? "hands.clap.fill" : "hands.clap",
                      tint: trigger.isListening ? .green : .white.opacity(0.6),
                      text: trigger.isListening ? L("박수 감지 켬") : L("박수 감지 끔"))
        host.setNeedsMenuUpdate()
    }

    /// 앱 배치가 켜져 있을 때만 메뉴와 ⌃⌥⌘M(MacMagic과 같은 단축키)을 쓴다
    private func updateLayoutControls(active: Bool) {
        if active, running, clapHotKey == nil {
            clapHotKey = HotKey(keyCode: kVK_ANSI_M, modifiers: cmdKey | optionKey | controlKey) { [weak self] in
                self?.toggleClapListening()
            }
        } else if !active {
            clapHotKey = nil
        }
        host.setNeedsMenuUpdate()
    }
}

/// 매직 설정 공통 틀: 위에 켜기 스위치, 꺼져 있으면 아래 설정은 흐리게
struct MagicPane<Content: View>: View {
    @Binding var isOn: Bool
    let title: String
    let detail: String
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

            // 아래 화면은 스크롤 내용 높이를 최소 높이로 알려 와서, 그대로 두면 창보다 커지고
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

struct MagicLayoutPane: View {
    @ObservedObject var trigger: LayoutTriggerManager
    @ObservedObject var displayLayout: DisplayLayoutManager

    var body: some View {
        LayoutSettingsView(displayLayout: displayLayout, profile: $trigger.profile, onTriggerTest: { trigger.trigger() })
    }
}

struct MagicProximityPane: View {
    @ObservedObject var trigger: LayoutTriggerManager

    var body: some View {
        ProximitySettingsView(profile: $trigger.profile, monitor: trigger.proximityMonitor)
    }
}
