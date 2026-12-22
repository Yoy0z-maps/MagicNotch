import AppKit
import Carbon.HIToolbox
import MagicNotchCore
import SwiftUI

/// 앱 전체에서 함께 쓰는 서비스
@MainActor
final class AppServices {
    let settings: AppSettings
    let clipboard: ClipboardService
    let tray: FileTrayStore
    let battery: BatteryMonitor
    let audio = AudioOutputService()
    let network = NetworkStatusService()
    let media = NowPlayingService()
    /// MacMagic에서 가져온 기능 (사운드, 앱 배치, 근접 감지). 스냅샷 구성에서는 nil.
    let magic: MagicServices?
    /// 자동 업데이트 (Sparkle). 스냅샷 구성에서는 nil.
    let updates: UpdateController?

    init() {
        settings = AppSettings()
        clipboard = ClipboardService(settings: settings)
        tray = FileTrayStore()
        battery = BatteryMonitor()
        magic = MagicServices(settings: settings)
        updates = UpdateController()
    }

    /// 실제 키체인·데이터 폴더를 건드리지 않는 구성 (스냅샷·미리보기용)
    init(sandboxDirectory: URL, defaults: UserDefaults, withMagic: Bool = false) {
        settings = AppSettings(defaults: defaults)
        clipboard = ClipboardService(settings: settings, keyProvider: InMemoryKeyProvider(), directory: sandboxDirectory)
        tray = FileTrayStore(directory: sandboxDirectory)
        battery = BatteryMonitor()
        // 시작(start)하지 않으면 마이크·블루투스·카메라를 건드리지 않는다
        magic = withMagic ? MagicServices(settings: settings) : nil
        updates = nil
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var services: AppServices!
    private var screens: NotchScreenManager!
    private var statusItem: NSStatusItem?
    private var hotKeys: [HotKey] = []
    private var hud: HUDController!
    private var clapMenuItem: NSMenuItem?
    private var layoutMenuItems: [NSMenuItem] = []
    private var updateMenuItem: NSMenuItem?
    private var clapHotKey: HotKey?
    private var hudObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        // 예전 이름(MMNotch)의 설정·데이터를 먼저 옮긴다
        LegacyMigration.run()
        services = AppServices()
        screens = NotchScreenManager(services: services)

        services.clipboard.onCapture = { [weak self] event in
            self?.handleCapture(event)
        }
        services.battery.onPowerSourceChange = { [weak self] battery in
            self?.screens.showPeek(NotchPeek(
                kind: .power,
                symbol: battery.isPluggedIn ? "bolt.fill" : battery.symbolName,
                tint: battery.isPluggedIn ? .green : .white,
                text: "\(battery.level)%"
            ))
        }

        hud = HUDController(audio: services.audio, settings: services.settings) { [weak self] peek in
            self?.screens.showPeek(peek)
        }
        services.audio.onDeviceChange = { [weak self] device, previous in
            self?.handleOutputDeviceChange(device, previous: previous)
        }
        services.network.onChange = { [weak self] change in
            self?.handleNetworkChange(change)
        }
        services.magic?.onLayoutActiveChange = { [weak self] active in
            self?.updateLayoutControls(active: active)
        }
        services.magic?.layoutTrigger.onTriggered = { [weak self] source in
            self?.screens.showPeek(NotchPeek(kind: .layout, symbol: "wand.and.stars", tint: .purple, text: source ?? String(localized: "앱 배치")))
        }
        hudObserver = NotificationCenter.default.addObserver(forName: .magicNotchHUDSettingsChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.services.media.setEnabled(self.services.settings.mediaEnabled)
            }
        }

        services.clipboard.start()
        services.battery.start()
        services.audio.start()
        services.network.start()
        services.media.setEnabled(services.settings.mediaEnabled)
        services.media.start()
        hud.start()
        services.magic?.start()
        screens.start()
        setUpStatusItem()
        setUpHotKeys()
        startUpdates()
        refreshBluetoothBattery(for: services.audio.device)
    }

    // MARK: 장치·네트워크 알림

    private func handleOutputDeviceChange(_ device: AudioOutputService.Device, previous: AudioOutputService.Device?) {
        services.audio.setBluetoothBattery(nil)
        refreshBluetoothBattery(for: device)
        guard services.settings.showConnectionPeeks, device.id != previous?.id else { return }
        // 블루투스 기기는 배터리를 받아 온 뒤에 띄운다
        if device.transport != .bluetooth {
            screens.showPeek(NotchPeek(kind: .audioDevice, symbol: device.symbolName, tint: .white, text: device.name))
        }
    }

    private func refreshBluetoothBattery(for device: AudioOutputService.Device?) {
        guard let device, device.transport == .bluetooth else { return }
        let name = device.name
        let wantsPeek = services.settings.showConnectionPeeks
        Task { @MainActor [weak self] in
            // 연결 직후에는 배터리 정보가 아직 없을 때가 있어 한 번 더 시도
            var levels = await BluetoothBattery.levels(forDeviceNamed: name)
            if levels == nil {
                try? await Task.sleep(for: .seconds(3))
                levels = await BluetoothBattery.levels(forDeviceNamed: name)
            }
            guard let self, self.services.audio.device?.name == name else { return }
            self.services.audio.setBluetoothBattery(levels)
            if wantsPeek {
                self.screens.showPeek(NotchPeek(
                    kind: .audioDevice,
                    symbol: device.symbolName,
                    tint: (levels?.lowest ?? 100) <= 20 ? .red : .white,
                    text: levels?.summary ?? name
                ))
            }
        }
    }

    private func handleNetworkChange(_ change: NetworkStatusService.Change) {
        guard services.settings.showConnectionPeeks else { return }
        switch change {
        case .connection(let connection, _):
            screens.showPeek(NotchPeek(
                kind: .network,
                symbol: connection.symbolName,
                tint: connection == .offline ? .red : .white,
                text: connection.title
            ))
        case .vpn(let active):
            screens.showPeek(NotchPeek(
                kind: .vpn,
                symbol: active ? "lock.shield.fill" : "lock.open",
                tint: active ? .green : .white.opacity(0.7),
                text: active ? String(localized: "VPN 연결") : String(localized: "VPN 해제")
            ))
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        services?.clipboard.flush()
    }

    private func handleCapture(_ event: ClipboardService.CaptureEvent) {
        guard services.settings.showPeekOnCopy else { return }
        switch event {
        case .saved(let item):
            let symbol = switch item.kind {
            case .image: "photo.fill"
            case .file: "doc.fill"
            case .text, .richText: "doc.on.clipboard.fill"
            }
            screens.showPeek(NotchPeek(kind: .clipboard, symbol: symbol, tint: .green, text: String(localized: "복사됨")))
        case .skipped(.secret):
            screens.showPeek(NotchPeek(kind: .clipboard, symbol: "key.fill", tint: .orange, text: String(localized: "저장 안 함")))
        case .skipped:
            break
        }
    }

    // MARK: 메뉴 막대

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = MenuBarIcon.image   // 앱 아이콘과 같은 마법봉 (템플릿 이미지)

        let menu = NSMenu()
        menu.addItem(withTitle: String(localized: "클립보드 열기"), action: #selector(openClipboard), keyEquivalent: "v")
            .keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(withTitle: String(localized: "파일 트레이 열기"), action: #selector(openTray), keyEquivalent: "")
        let pause = menu.addItem(withTitle: String(localized: "클립보드 기록 일시정지"), action: #selector(togglePause(_:)), keyEquivalent: "")
        pause.state = .off
        if services.magic != nil {
            // 앱 배치를 켰을 때만 보인다
            let separator = NSMenuItem.separator()
            menu.addItem(separator)
            let run = menu.addItem(withTitle: String(localized: "지금 앱 배치"), action: #selector(runLayout), keyEquivalent: "")
            let clap = menu.addItem(withTitle: String(localized: "박수 감지"), action: #selector(toggleClap(_:)), keyEquivalent: "m")
            clap.keyEquivalentModifierMask = [.control, .option, .command]
            clapMenuItem = clap
            layoutMenuItems = [separator, run, clap]
            for item in layoutMenuItems { item.isHidden = !(services.magic?.layoutActive ?? false) }
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: String(localized: "설정…"), action: #selector(openSettings), keyEquivalent: ",")
        if let updates = services.updates {
            let check = NSMenuItem(title: String(localized: "업데이트 확인…"), action: #selector(UpdateController.checkForUpdates(_:)), keyEquivalent: "")
            check.target = updates
            menu.addItem(check)
            updateMenuItem = check
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: String(localized: "Magic Notch 종료"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for menuItem in menu.items where menuItem.action != #selector(NSApplication.terminate(_:)) && menuItem !== updateMenuItem {
            menuItem.target = self
        }
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    // MARK: 자동 업데이트

    private func startUpdates() {
        guard let updates = services.updates else { return }
        // 예약된 확인에서 새 버전을 찾으면 노치 옆에 알리고, 메뉴 항목 제목을 바꾼다
        updates.onGentleReminder = { [weak self] version in
            self?.screens.showPeek(NotchPeek(kind: .update, symbol: "arrow.down.circle.fill", tint: .blue,
                                             text: String(localized: "새 버전 \(version)")))
        }
        updates.onPendingVersionChange = { [weak self] version in
            self?.updateMenuItem?.title = version.map { String(localized: "새 버전 \($0) 설치…") }
                ?? String(localized: "업데이트 확인…")
        }
        updates.start()
    }

    @objc private func runLayout() { services.magic?.layoutTrigger.trigger() }

    @objc private func toggleClap(_ sender: NSMenuItem) { toggleClapListening() }

    private func toggleClapListening() {
        guard let trigger = services.magic?.layoutTrigger else { return }
        trigger.toggleListening()
        screens.showPeek(NotchPeek(
            kind: .layout,
            symbol: trigger.isListening ? "hands.clap.fill" : "hands.clap",
            tint: trigger.isListening ? .green : .white.opacity(0.6),
            text: trigger.isListening ? String(localized: "박수 감지 켬") : String(localized: "박수 감지 끔")
        ))
    }

    @objc private func openClipboard() { screens.toggle(tab: .clipboard) }
    @objc private func openTray() { screens.toggle(tab: .tray) }
    @objc private func openSettings() { SettingsWindowController.shared.show(services: services) }

    @objc private func togglePause(_ sender: NSMenuItem) {
        let paused = !services.clipboard.isPaused
        services.clipboard.setPaused(paused)
        sender.state = paused ? .on : .off
    }

    // MARK: 단축키

    private func setUpHotKeys() {
        if let clipboardKey = HotKey(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey, handler: { [weak self] in
            self?.screens.toggle(tab: .clipboard)
        }) {
            hotKeys.append(clipboardKey)
        }
        updateLayoutControls(active: services.magic?.layoutActive ?? false)
    }

    /// 앱 배치가 켜져 있을 때만 메뉴와 ⌃⌥⌘M(MacMagic과 같은 단축키)을 쓴다
    private func updateLayoutControls(active: Bool) {
        for item in layoutMenuItems { item.isHidden = !active }
        if active, clapHotKey == nil {
            clapHotKey = HotKey(keyCode: kVK_ANSI_M, modifiers: cmdKey | optionKey | controlKey) { [weak self] in
                self?.toggleClapListening()
            }
        } else if !active {
            clapHotKey = nil
        }
    }
}

extension AppDelegate: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        clapMenuItem?.state = services.magic?.layoutTrigger.isListening == true ? .on : .off
    }
}
