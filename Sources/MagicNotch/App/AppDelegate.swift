import AppKit
import Carbon.HIToolbox
import MagicNotchCore
import MagicNotchKit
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
    /// 자동 업데이트 (Sparkle). 스냅샷 구성에서는 nil.
    let updates: UpdateController?
    /// 플러그인 (창 정렬, 메뉴 막대 정리, 매직, 캡처 …)
    let plugins: PluginManager

    init(pluginHost: any PluginHost) {
        settings = AppSettings()
        clipboard = ClipboardService(settings: settings)
        tray = FileTrayStore()
        battery = BatteryMonitor()
        updates = UpdateController()
        // ⌥를 누른 채 실행하면 플러그인을 불러오지 않는다 (문제가 생긴 플러그인을 끄기 위한 안전 모드)
        plugins = PluginManager(host: pluginHost, safeMode: NSEvent.modifierFlags.contains(.option))
    }

    /// 실제 키체인·데이터 폴더를 건드리지 않는 구성 (스냅샷·미리보기용). 플러그인은 불러오지 않는다.
    init(sandboxDirectory: URL, defaults: UserDefaults) {
        settings = AppSettings(defaults: defaults)
        clipboard = ClipboardService(settings: settings, keyProvider: InMemoryKeyProvider(), directory: sandboxDirectory)
        tray = FileTrayStore(directory: sandboxDirectory)
        battery = BatteryMonitor()
        updates = nil
        plugins = PluginManager(host: SnapshotPluginHost(),
                                directory: sandboxDirectory.appending(path: "Plugins", directoryHint: .isDirectory),
                                defaults: defaults)
    }
}

/// 스냅샷용: 아무것도 하지 않는 플러그인 호스트
@MainActor
final class SnapshotPluginHost: PluginHost {
    /// 기본은 이 빌드의 버전. 예전 앱처럼 굴어 보려면 버전을 준다.
    let appVersion: String

    init(appVersion: String? = nil) {
        self.appVersion = appVersion
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    func showPeek(symbol: String, tint: Color, text: String) {}
    var isAccessibilityTrusted: Bool { false }
    func requestAccessibility() {}
    func addToFileTray(_ urls: [URL]) {}
    func setNeedsMenuUpdate() {}
    func openSettings(paneID: String?) {}
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var services: AppServices!
    private var screens: NotchScreenManager!
    private var statusItem: NSStatusItem?
    private var hotKeys: [HotKey] = []
    private var hud: HUDController!
    private var updateMenuItem: NSMenuItem?
    private var hudObserver: NSObjectProtocol?
    /// 메뉴에 넣은 플러그인 항목 (다시 만들 때 지운다)
    private var pluginMenuItems: [NSMenuItem] = []
    private var settingsMenuItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        // 예전 이름(MMNotch)의 설정·데이터를 먼저 옮긴다
        LegacyMigration.run()
        services = AppServices(pluginHost: self)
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
        screens.start()
        setUpStatusItem()
        setUpHotKeys()
        startPlugins()
        startUpdates()
        refreshBluetoothBattery(for: services.audio.device)

        if !OnboardingWindowController.isCompleted {
            // 노치 창이 자리 잡은 뒤에 띄운다
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                guard let self else { return }
                OnboardingWindowController.shared.show(services: self.services)
            }
        }
    }

    // MARK: 플러그인

    /// 마법봉 항목을 먼저 만든 뒤에 불러와야, 플러그인이 만드는 메뉴 막대 항목(화살표·구분선 등)이 마법봉 왼쪽에 놓인다
    private func startPlugins() {
        services.plugins.onChange = { [weak self] in self?.rebuildPluginMenu() }
        // 플러그인을 직접 설치하면 그 플러그인에 필요한 권한(손쉬운 사용·화면 기록)을 바로 안내한다
        services.plugins.onInstalledByUser = { info in
            PluginPermissionWindowController.shared.showIfNeeded(name: info.name, symbol: info.symbol, declared: info.permissions)
        }
        services.plugins.start()
        rebuildPluginMenu()
        if let crashed = services.plugins.crashedPluginName {
            screens.showPeek(NotchPeek(kind: .plugin, symbol: "exclamationmark.triangle.fill", tint: .orange,
                                       text: String(localized: "\(crashed) 플러그인을 껐습니다")))
        }
        services.plugins.onMigrated = { [weak self] name in
            self?.screens.showPeek(NotchPeek(kind: .plugin, symbol: "puzzlepiece.extension.fill", tint: .purple,
                                             text: String(localized: "\(name) 기능을 플러그인으로 옮겼습니다")))
        }
        Task { await services.plugins.migrateBuiltInFeatures() }
        pluginsStarted = true
        if !pendingOpenURLs.isEmpty {
            let urls = pendingOpenURLs
            pendingOpenURLs = []
            application(NSApp, open: urls)
        }
    }

    private var askedForPermission = false

    private func showPermissionNeeded() {
        screens.showPeek(NotchPeek(kind: .plugin, symbol: "hand.raised.fill", tint: .orange,
                                   text: String(localized: "손쉬운 사용 권한 필요")))
        // 시스템 안내 창은 한 번만 띄운다 (같은 실행 중에는 노치 알림만)
        guard !askedForPermission else { return }
        askedForPermission = true
        PasteSimulator.requestTrust()
    }

    /// 켜져 있는 플러그인의 메뉴 항목을 "설정…" 위에 넣는다
    private func rebuildPluginMenu() {
        guard let menu = statusItem?.menu, let settingsMenuItem else { return }
        for item in pluginMenuItems { menu.removeItem(item) }
        pluginMenuItems = []
        let items = services.plugins.menuItems()
        guard !items.isEmpty else { return }
        var index = menu.index(of: settingsMenuItem)
        for item in items + [NSMenuItem.separator()] {
            menu.insertItem(item, at: index)
            pluginMenuItems.append(item)
            index += 1
        }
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
        if case .saved = event {
            NotificationCenter.default.post(name: .magicNotchDidCaptureClipboard, object: nil)
        }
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
        menu.addItem(.separator())
        // 플러그인 항목은 여기("설정…" 위)에 들어간다
        menu.addItem(withTitle: String(localized: "플러그인 스토어…"), action: #selector(openPluginStore), keyEquivalent: "")
        settingsMenuItem = menu.addItem(withTitle: String(localized: "설정…"), action: #selector(openSettingsWindow), keyEquivalent: ",")
        if let updates = services.updates {
            let check = NSMenuItem(title: String(localized: "업데이트 확인…"), action: #selector(UpdateController.checkForUpdates(_:)), keyEquivalent: "")
            check.target = updates
            menu.addItem(check)
            updateMenuItem = check
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: String(localized: "Magic Notch 종료"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for menuItem in menu.items where menuItem.action != #selector(NSApplication.terminate(_:)) && menuItem !== updateMenuItem
            && menuItem.submenu == nil {
            menuItem.target = self
        }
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

    @objc private func openClipboard() { screens.toggle(tab: .clipboard) }
    @objc private func openTray() { screens.toggle(tab: .tray) }
    @objc private func openSettingsWindow() { SettingsWindowController.shared.show(services: services) }
    @objc private func openPluginStore() { PluginStoreWindowController.shared.show(services: services) }

    // MARK: 파일 열기 ("다음으로 열기 → Magic Notch", Dock 아이콘에 끌어 놓기)

    /// 앱이 켜지기 전에 받은 파일 (다음으로 열기로 앱을 실행했을 때)
    private var pendingOpenURLs: [URL] = []
    private var pluginsStarted = false

    func application(_ application: NSApplication, open urls: [URL]) {
        guard pluginsStarted, let services else {
            pendingOpenURLs += urls
            return
        }
        let unhandled = services.plugins.openFiles(urls)
        guard let first = unhandled.first else { return }
        // 이 파일을 여는 플러그인이 설치되어 있지 않으면 스토어에서 그 플러그인을 보여 준다
        Task { @MainActor in
            if services.plugins.catalogState != .loaded { await services.plugins.refreshCatalog() }
            if let entry = services.plugins.catalogEntry(opening: first) {
                PluginStoreWindowController.shared.show(services: services, pluginID: entry.id)
                screens.showPeek(NotchPeek(kind: .plugin, symbol: "puzzlepiece.extension.fill", tint: .purple,
                                           text: String(localized: "이 파일을 열려면 플러그인이 필요합니다")))
            } else {
                screens.showPeek(NotchPeek(kind: .plugin, symbol: "questionmark.folder", tint: .orange,
                                           text: String(localized: "열 수 없는 파일입니다")))
            }
        }
    }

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
    }
}

// MARK: - 플러그인에 내주는 기능

extension AppDelegate: PluginHost {
    var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    func showPeek(symbol: String, tint: Color, text: String) {
        screens?.showPeek(NotchPeek(kind: .plugin, symbol: symbol, tint: tint, text: text))
    }

    var isAccessibilityTrusted: Bool { PasteSimulator.isTrusted }

    func requestAccessibility() { showPermissionNeeded() }

    func addToFileTray(_ urls: [URL]) { services.tray.add(urls) }

    func setNeedsMenuUpdate() { rebuildPluginMenu() }

    func openSettings(paneID: String?) {
        SettingsWindowController.shared.show(services: services, paneID: paneID)
    }

    func toggleNotchPanel(id: String) {
        screens?.togglePluginPanel(id)
    }
}
