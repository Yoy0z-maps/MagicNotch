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
    /// 플러그인 (창 정렬, 메뉴 막대 정리, 작업 공간, 캡처 …)
    let plugins: PluginManager
    /// 앱과 플러그인의 단축키 (설정 → 단축키)
    let shortcuts: ShortcutCenter

    init(pluginHost: any PluginHost) {
        settings = AppSettings()
        clipboard = ClipboardService(settings: settings)
        tray = FileTrayStore()
        battery = BatteryMonitor()
        updates = UpdateController()
        // ⌥를 누른 채 실행하면 플러그인을 불러오지 않는다 (문제가 생긴 플러그인을 끄기 위한 안전 모드)
        plugins = PluginManager(host: pluginHost, safeMode: NSEvent.modifierFlags.contains(.option))
        shortcuts = ShortcutCenter()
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
        shortcuts = ShortcutCenter(defaults: defaults, registersHotKeys: false)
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

    /// 스토어 그림에서 권한이 있는 모습으로 그릴 때 켠다
    var assumesTrusted = false

    func showPeek(symbol: String, tint: Color, text: String) {}
    var isAccessibilityTrusted: Bool { assumesTrusted }
    func requestAccessibility() {}
    func addToFileTray(_ urls: [URL]) {}
    func setNeedsMenuUpdate() {}
    func openSettings(paneID: String?) {}
    /// 스토어 그림이 플러그인 표시를 그릴 수 있게 받아 둔다
    private(set) var liveActivities: [String: PluginLiveActivity] = [:]
    func setLiveActivity(_ activity: PluginLiveActivity?, id: String) { liveActivities[id] = activity }
    /// 플러그인이 맡긴 단축키 (점검용. 단축키를 실제로 등록하지는 않는다)
    private(set) var shortcuts: [String: PluginShortcut] = [:]
    func registerShortcut(_ shortcut: PluginShortcut, action: @escaping @MainActor () -> Void) { shortcuts[shortcut.id] = shortcut }
    func unregisterShortcut(id: String) { shortcuts[id] = nil }
    func currentShortcut(id: String) -> KeyCombo? { shortcuts[id]?.defaultCombo }
    /// 플러그인이 마법봉 자리에 보인 그림 (점검용)
    private(set) var menuBarIcons: [String: NSImage] = [:]
    func setMenuBarIcon(_ image: NSImage?, id: String) { menuBarIcons[id] = image }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var services: AppServices!
    private var screens: NotchScreenManager!
    private var statusItem: NSStatusItem?
    private var clipboardMenuItem: NSMenuItem?
    private var pauseMenuItem: NSMenuItem?
    private var hud: HUDController!
    private var updateMenuItem: NSMenuItem?
    private var hudObserver: NSObjectProtocol?
    /// 메뉴에 넣은 플러그인 항목 (다시 만들 때 지운다)
    private var pluginMenuItems: [NSMenuItem] = []
    private var settingsMenuItem: NSMenuItem?
    /// 마법봉을 오른쪽 클릭하면 보이는 메뉴 (왼쪽 클릭은 노치를 펼친다)
    private var statusMenu: NSMenu?
    /// 플러그인이 마법봉 자리에 보이는 그림 (가장 나중에 켠 것이 보인다)
    private var menuBarIcons: [(id: String, image: NSImage)] = []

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
        services.plugins.onPluginStopped = { [weak self] id in
            guard let self else { return }
            services.shortcuts.removeAll(pluginID: id)
            menuBarIcons.removeAll { $0.id == id || $0.id.hasPrefix(id + ".") }
            showMenuBarIcon()
        }
        services.plugins.onChange = { [weak self] in
            self?.rebuildPluginMenu()
            self?.syncHeaderItems()
        }
        // 플러그인을 직접 설치하면 그 플러그인에 필요한 권한(손쉬운 사용·화면 기록)을 바로 안내한다
        services.plugins.onInstalledByUser = { info in
            PluginPermissionWindowController.shared.showIfNeeded(name: info.name, symbol: info.symbol, declared: info.permissions)
        }
        services.plugins.start()
        rebuildPluginMenu()
        syncHeaderItems()
        if let crashed = services.plugins.crashedPluginName {
            screens.showPeek(NotchPeek(kind: .plugin, symbol: "exclamationmark.triangle.fill", tint: .orange,
                                       text: String(localized: "\(crashed) 플러그인을 껐습니다")))
        }
        services.plugins.onMigrated = { [weak self] names in
            NSLog("Magic Notch: 매직을 새 플러그인으로 옮김 — \(names.joined(separator: ", "))")
            self?.screens.showPeek(NotchPeek(kind: .plugin, symbol: "puzzlepiece.extension.fill", tint: .purple,
                                             text: String(localized: "매직을 새 플러그인으로 옮겼습니다")))
        }
        services.plugins.onMagicRetired = { [weak self] in
            self?.screens.showPeek(NotchPeek(kind: .plugin, symbol: "puzzlepiece.extension.fill", tint: .purple,
                                             text: String(localized: "매직은 스토어의 새 플러그인으로 바뀌었습니다")))
        }
        Task { await services.plugins.migrateBuiltInFeatures() }
        pluginsStarted = true
        if !pendingOpenURLs.isEmpty {
            let urls = pendingOpenURLs
            pendingOpenURLs = []
            application(NSApp, open: urls)
        }
    }


    private func showPermissionNeeded() {
        screens.showPeek(NotchPeek(kind: .plugin, symbol: "hand.raised.fill", tint: .orange,
                                   text: String(localized: "손쉬운 사용 권한 필요")))
        // 요청 창이 다시 뜨지 않으면 시스템 설정의 손쉬운 사용을 연다 (예전에는 노치 알림만 떠서 어디서 허용할지 몰랐다)
        PasteSimulator.requestTrustOrOpenSettings()
    }

    /// 새로 켜진 플러그인 화면의 버튼을 위쪽 막대에 넣는다 (처음 한 번만)
    private func syncHeaderItems() {
        services.settings.syncHeaderPanels(services.plugins.notchPanels.map(\.id))
    }

    /// 켜져 있는 플러그인의 메뉴 항목을 "설정…" 위에 넣는다
    private func rebuildPluginMenu() {
        guard let menu = statusMenu, let settingsMenuItem else { return }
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
        services?.plugins.stopAll()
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
        clipboardMenuItem = menu.addItem(withTitle: String(localized: "클립보드 열기"), action: #selector(openClipboard), keyEquivalent: "")
        menu.addItem(withTitle: String(localized: "파일 트레이 열기"), action: #selector(openTray), keyEquivalent: "")
        let pause = menu.addItem(withTitle: String(localized: "클립보드 기록 일시정지"), action: #selector(togglePause(_:)), keyEquivalent: "")
        pause.state = .off
        pauseMenuItem = pause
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
        // 왼쪽 클릭: 노치 펼치기·접기, 오른쪽 클릭(또는 ⌃ 클릭): 메뉴 (설정은 여기서만 연다)
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        item.button?.toolTip = String(localized: "클릭: 노치 열기 · 오른쪽 클릭: 메뉴")
        item.button?.setAccessibilityLabel("Magic Notch")
        statusMenu = menu
        statusItem = item
    }

    /// 플러그인이 준 그림이 있으면 그것을, 없으면 마법봉을 보인다. 움직이는 그림이면 1초에 여러 번 불린다.
    private func showMenuBarIcon() {
        guard let statusItem else { return }
        let icon = menuBarIcons.last?.image
        // 너비가 바뀔 때만 다시 놓는다 (옆 아이콘이 흔들리지 않게)
        let length = icon.map { max($0.size.width + 6, NSStatusBar.system.thickness) } ?? NSStatusItem.squareLength
        if statusItem.length != length { statusItem.length = length }
        statusItem.button?.image = icon ?? MenuBarIcon.image
    }

    @objc private func statusItemClicked(_ sender: Any?) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showStatusMenu()
        } else {
            screens.toggle(tab: .home)
        }
    }

    /// 메뉴를 마법봉 아래에 띄운다 (메뉴를 잠깐 달았다가 떼야 강조 표시가 제대로 된다)
    private func showStatusMenu() {
        guard let statusItem, let statusMenu else { return }
        statusItem.menu = statusMenu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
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
        toggleClipboardPause()
    }

    private func toggleClipboardPause() {
        let paused = !services.clipboard.isPaused
        services.clipboard.setPaused(paused)
        pauseMenuItem?.state = paused ? .on : .off
    }

    // MARK: 단축키 (설정 → 단축키에서 바꾼다)

    private func setUpHotKeys() {
        let center = services.shortcuts
        func app(_ id: String, _ title: String, _ combo: KeyCombo?, _ action: @escaping @MainActor () -> Void) {
            center.define(ShortcutCenter.Item(id: "app.\(id)", title: title, group: .app, defaultCombo: combo, action: action))
        }
        app("clipboard", String(localized: "클립보드 기록 열기"), KeyCombo(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey)) { [weak self] in
            self?.screens.toggle(tab: .clipboard)
        }
        app("notch", String(localized: "노치 열기·닫기"), nil) { [weak self] in self?.screens.toggle(tab: .home) }
        app("tray", String(localized: "파일 트레이 열기"), nil) { [weak self] in self?.screens.toggle(tab: .tray) }
        app("pause", String(localized: "클립보드 기록 일시정지·다시 시작"), nil) { [weak self] in
            guard let self else { return }
            self.toggleClipboardPause()
            let paused = self.services.clipboard.isPaused
            self.screens.showPeek(NotchPeek(kind: .plugin, symbol: paused ? "pause.circle.fill" : "play.circle.fill",
                                            tint: paused ? .orange : .green,
                                            text: paused ? String(localized: "클립보드 기록 일시정지") : String(localized: "클립보드 기록 다시 시작")))
        }
        app("settings", String(localized: "설정 열기"), nil) { [weak self] in self?.openSettingsWindow() }
        // 조합이 바뀌면 메뉴의 단축키 표시도 바꾼다 (플러그인 메뉴 포함)
        center.onChange = { [weak self] in
            self?.updateMenuShortcuts()
            self?.rebuildPluginMenu()
        }
        updateMenuShortcuts()
        // 플러그인이 단축키를 맡긴 뒤에 한 번 확인하고, 겹치는 게 새로 생겼으면 노치에 알린다
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in self?.noticeShortcutConflicts() }
    }

    /// 메뉴의 "클립보드 열기" 옆 단축키 표시를 지금 조합에 맞춘다
    private func updateMenuShortcuts() {
        guard let item = clipboardMenuItem else { return }
        if let combo = services.shortcuts.combo(for: "app.clipboard"), let key = combo.menuKeyEquivalent {
            item.keyEquivalent = key
            item.keyEquivalentModifierMask = combo.modifierFlags
        } else {
            item.keyEquivalent = ""
            item.keyEquivalentModifierMask = []
        }
    }

    private func noticeShortcutConflicts() {
        let center = services.shortcuts
        center.refreshProblems()
        let signature = center.conflictSignature
        let key = "shortcutConflictNotice"
        defer { UserDefaults.standard.set(signature, forKey: key) }
        guard !signature.isEmpty, signature != UserDefaults.standard.string(forKey: key),
              let conflict = center.firstConflict else { return }
        screens.showPeek(NotchPeek(kind: .plugin, symbol: "keyboard.badge.exclamationmark", tint: .orange,
                                   text: String(localized: "단축키가 겹칩니다: \(conflict.combo.displayString)")))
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

    func setLiveActivity(_ activity: PluginLiveActivity?, id: String) {
        services?.plugins.setLiveActivity(activity, id: id)
    }

    func registerShortcut(_ shortcut: PluginShortcut, action: @escaping @MainActor () -> Void) {
        guard let services else { return }
        let pluginID = String(shortcut.id.split(separator: ".", maxSplits: 1).first ?? Substring(shortcut.id))
        services.shortcuts.define(ShortcutCenter.Item(id: shortcut.id, title: shortcut.title, group: .plugin(pluginID),
                                                      defaultCombo: shortcut.defaultCombo, action: action))
    }

    func unregisterShortcut(id: String) {
        services?.shortcuts.remove(id: id)
    }

    func currentShortcut(id: String) -> KeyCombo? {
        guard let center = services?.shortcuts, center.item(id) != nil else { return nil }
        return center.combo(for: id)
    }

    func openShortcutSettings() {
        openSettings(paneID: SettingsPane.shortcuts.rawValue)
    }

    func setMenuBarIcon(_ image: NSImage?, id: String) {
        if let image {
            if let index = menuBarIcons.firstIndex(where: { $0.id == id }) {
                menuBarIcons[index].image = image
                // 다른 플러그인 그림에 가려져 있으면 다시 그릴 필요가 없다
                guard index == menuBarIcons.count - 1 else { return }
            } else {
                menuBarIcons.append((id, image))
            }
        } else {
            menuBarIcons.removeAll { $0.id == id }
        }
        showMenuBarIcon()
    }
}
