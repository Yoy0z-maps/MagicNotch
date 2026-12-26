import AppKit
import MagicNotchCore
import MagicNotchKit
import Observation
import Security

/// 설치된 플러그인 하나
@MainActor
@Observable
final class InstalledPlugin: @MainActor Identifiable {
    enum State: Equatable {
        case running
        case disabled
        case failed(String)
        /// 새 버전을 설치했지만 지금 실행 중인 건 예전 코드 → 다시 시작해야 적용
        case needsRestart
    }

    /// 번들 Info.plist에서 읽은 정보 (지금 언어로 번역된 값)
    struct Info: Equatable {
        var id: String
        var bundleIdentifier: String
        var name: String
        var summary: String
        var symbol: String
        var version: String
        var build: Int
        var apiVersion: Int
        var minimumAppVersion: String
        var permissions: [String]
        /// 환영 화면에 보일 "직접 해 보기" 안내와, 해냈을 때 플러그인이 보내는 이벤트 이름
        var tryIt: String?
        var tryItEvent: String?
    }

    var id: String { info.id }
    var bundleURL: URL
    var info: Info
    var state: State
    @ObservationIgnored var instance: (any MagicNotchPlugin)?
    /// `instance`를 켜 두었는지. 업데이트를 받아 `needsRestart`가 되어도 예전 코드는 계속 켜져 있다.
    var isActive = false

    init(bundleURL: URL, info: Info, state: State) {
        self.bundleURL = bundleURL
        self.info = info
        self.state = state
    }

    /// 메뉴·설정·노치 화면을 보일지. 다시 시작을 기다리는 동안에도 켜져 있는 예전 코드를 계속 쓴다.
    var isRunning: Bool { state == .running || (state == .needsRestart && isActive) }

    func deactivate() {
        if isActive { instance?.stop() }
        isActive = false
    }
}

/// 플러그인 찾기·설치·불러오기·켜고 끄기
///
/// - 설치 위치: ~/Library/Application Support/MagicNotch/Plugins/<ID>.mnplugin
/// - 목록: GitHub 릴리스의 catalog.json (Info.plist `MNPluginCatalogURL`, 개발 중에는 `pluginCatalogURL` 기본값으로 바꿀 수 있다)
/// - 확인: zip의 SHA-256·Ed25519 서명(SUPublicEDKey) → 번들 코드 서명(앱과 같은 Team ID) → 라이브러리 검증(macOS)
/// - 불러온 코드는 내릴 수 없어서, 실행 중에 새 버전을 설치하면 다시 시작해야 적용된다.
@MainActor
@Observable
final class PluginManager {
    enum CatalogState: Equatable {
        case idle, loading, loaded
        case failed(String)
    }

    private(set) var installed: [InstalledPlugin] = []
    private(set) var catalog: [PluginCatalog.Entry] = []
    private(set) var catalogState: CatalogState = .idle
    /// 플러그인이 접힌 노치 옆에 띄운 표시 (켠 순서. 마지막 것이 보인다)
    private(set) var liveActivities: [(id: String, activity: PluginLiveActivity)] = []
    /// 설치·업데이트 중인 플러그인 ID
    private(set) var busy: Set<String> = []
    private(set) var installErrors: [String: String] = [:]
    /// ⌥를 누른 채 실행해 플러그인을 하나도 불러오지 않았다
    let safeMode: Bool
    /// 업데이트를 자동으로 내려받아 다음 실행 때 적용
    var autoUpdate: Bool {
        didSet { defaults.set(autoUpdate, forKey: "pluginAutoUpdate") }
    }

    /// 메뉴·설정 화면을 다시 만들 때
    @ObservationIgnored var onChange: (() -> Void)?
    /// 사용자가 직접 설치·업데이트한 뒤 (권한 안내 창을 띄울 곳에 알린다)
    @ObservationIgnored var onInstalledByUser: ((InstalledPlugin.Info) -> Void)?
    /// 지난 실행 때 불러오다 앱이 멈춘 플러그인 (꺼 두었다)
    @ObservationIgnored private(set) var crashedPluginName: String?

    @ObservationIgnored private let host: any PluginHost
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored let directory: URL
    /// 이번 실행에서 불러온 코드의 빌드 번호
    @ObservationIgnored private var loadedBuilds: [String: Int] = [:]
    /// 개발용 점검(--plugin-install-check)에서는 불러오기만 하고 켜지 않는다
    @ObservationIgnored var startsPlugins = true
    /// 테스트용: 번들 대신 이 함수가 만든 플러그인을 쓴다
    @ObservationIgnored var instanceLoader: ((InstalledPlugin) -> any MagicNotchPlugin)?

    private static let loadingMarkerKey = "pluginLoadingMarker"
    private static let lastCatalogCheckKey = "pluginLastCatalogCheck"

    nonisolated static var defaultDirectory: URL {
        ClipboardRepository.defaultDirectory().appending(path: "Plugins", directoryHint: .isDirectory)
    }

    init(host: any PluginHost, directory: URL = PluginManager.defaultDirectory, defaults: UserDefaults = .standard,
         safeMode: Bool = false) {
        self.host = host
        self.directory = directory
        self.defaults = defaults
        self.safeMode = safeMode
        defaults.register(defaults: ["pluginAutoUpdate": true])
        autoUpdate = defaults.bool(forKey: "pluginAutoUpdate")
    }

    // MARK: 시작

    /// 앱 시작 때 한 번: 설치된 플러그인을 찾아 켜 둔 것을 불러온다
    func start() {
        if let crashed = defaults.string(forKey: Self.loadingMarkerKey) {
            // 지난번에 이 플러그인을 불러오다 앱이 끝났다 → 꺼 둔다
            defaults.removeObject(forKey: Self.loadingMarkerKey)
            defaults.set(true, forKey: Self.disabledKey(crashed))
            crashedPluginName = crashed
        }
        scanInstalled()
        if let crashed = crashedPluginName {
            crashedPluginName = installed.first { $0.id == crashed }?.info.name ?? crashed
        }
        guard !safeMode else { return }
        for plugin in installed where plugin.state == .running {
            load(plugin)
        }
        onChange?()
        // 하루에 한 번 목록을 확인하고, 업데이트가 있으면 내려받아 다음 실행 때 적용
        let last = defaults.object(forKey: Self.lastCatalogCheckKey) as? Date ?? .distantPast
        if Date().timeIntervalSince(last) > 24 * 60 * 60 {
            Task { await refreshCatalog(installUpdates: true) }
        }
    }

    private func scanInstalled() {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        installed = urls
            .filter { $0.pathExtension == "mnplugin" }
            .compactMap { url in
                guard let info = Self.readInfo(at: url) else { return nil }
                let disabled = defaults.bool(forKey: Self.disabledKey(info.id))
                return InstalledPlugin(bundleURL: url, info: info, state: disabled ? .disabled : .running)
            }
            .sorted { $0.info.name.localizedStandardCompare($1.info.name) == .orderedAscending }
    }

    // MARK: 켜기·끄기

    func setEnabled(_ plugin: InstalledPlugin, _ enabled: Bool) {
        defaults.set(!enabled, forKey: Self.disabledKey(plugin.id))
        if enabled {
            plugin.state = .running
            load(plugin)
        } else {
            plugin.deactivate()
            plugin.state = .disabled
            clearLiveActivities(of: plugin.id)
            onPluginStopped?(plugin.id)
        }
        onChange?()
    }

    /// 앱을 끝낼 때: 켜져 있는 플러그인을 정리한다 (키 입력 막기, 잠자기 방지 등을 확실히 푼다)
    func stopAll() {
        for plugin in installed { plugin.deactivate() }
    }

    // MARK: 접힌 노치 옆 표시

    /// 지금 보일 표시 (가장 나중에 켠 것)
    var currentLiveActivity: PluginLiveActivity? { liveActivities.last?.activity }

    func setLiveActivity(_ activity: PluginLiveActivity?, id: String) {
        if let activity {
            if let index = liveActivities.firstIndex(where: { $0.id == id }) {
                // 내용만 바뀌면 순서는 그대로 (매초 바뀌는 글이 다른 플러그인 표시를 밀어내지 않게)
                if liveActivities[index].activity != activity { liveActivities[index].activity = activity }
            } else {
                liveActivities.append((id, activity))
            }
        } else {
            liveActivities.removeAll { $0.id == id }
        }
    }

    private func clearLiveActivities(of pluginID: String) {
        liveActivities.removeAll { $0.id == pluginID || $0.id.hasPrefix(pluginID + ".") }
    }

    private func load(_ plugin: InstalledPlugin) {
        if let instance = plugin.instance {
            if !plugin.isActive { instance.start() }
            plugin.isActive = true
            // 꺼 둔 동안 새 버전을 받았으면 켜지는 건 아직 예전 코드다
            plugin.state = loadedBuilds[plugin.id] == plugin.info.build ? .running : .needsRestart
            return
        }
        if loadedBuilds[plugin.id] != nil {
            // 이번 실행에서 지웠다가 다시 설치: 예전 코드가 아직 불려 있다
            plugin.state = .needsRestart
            return
        }
        if let instanceLoader {
            activate(plugin, instanceLoader(plugin))
            return
        }
        if let problem = Self.compatibilityProblem(plugin.info, appVersion: host.appVersion) {
            plugin.state = .failed(problem)
            return
        }
        if let problem = Self.codeSignatureProblem(at: plugin.bundleURL) {
            plugin.state = .failed(problem)
            return
        }
        guard let bundle = Bundle(url: plugin.bundleURL) else {
            plugin.state = .failed(String(localized: "플러그인 파일을 열 수 없습니다"))
            return
        }
        // 불러오거나 켜는 중에 앱이 끝나면 다음 실행 때 이 플러그인을 꺼 둔다
        defaults.set(plugin.id, forKey: Self.loadingMarkerKey)
        defer { defaults.removeObject(forKey: Self.loadingMarkerKey) }
        do {
            try bundle.loadAndReturnError()
        } catch {
            NSLog("Magic Notch: 플러그인 \(plugin.id)을(를) 불러오지 못했습니다 — \(error)")
            plugin.state = .failed(String(localized: "불러오지 못했습니다. 앱과 같은 개발자가 서명한 플러그인인지 확인하세요."))
            return
        }
        guard let type = bundle.principalClass as? any MagicNotchPlugin.Type else {
            plugin.state = .failed(String(localized: "플러그인 형식이 올바르지 않습니다"))
            return
        }
        activate(plugin, type.init(host: host))
    }

    private func activate(_ plugin: InstalledPlugin, _ instance: any MagicNotchPlugin) {
        plugin.instance = instance
        loadedBuilds[plugin.id] = plugin.info.build
        if startsPlugins { instance.start() }
        plugin.isActive = true
        plugin.state = .running
    }

    /// 예전 매직을 쓰던 사람을 1.3의 플러그인으로 한 번만 옮긴다.
    /// (0.x에서는 앱 기능, 1.0~1.2에서는 매직 플러그인이었고, 1.3에서 작업 공간·iPhone 근접 감지·이벤트 사운드로 나뉘었다)
    /// - 쓰던 기능만 조용히 설치한다. 설정은 새 플러그인이 같은 키를 읽어 그대로 이어진다.
    /// - 모두 설치되면 매직 플러그인을 지운다. 하나라도 실패하면 새로 넣은 것을 지우고 매직을 다시 켜 두었다가 다음 실행 때 다시 해 본다.
    /// - 매직 플러그인을 꺼 두었거나 아무 기능도 켜지 않았다면, 매직만 지우고 스토어에서 고르게 알린다.
    func migrateBuiltInFeatures() async {
        let key = "pluginMigration.magicSplit"
        guard !safeMode, !defaults.bool(forKey: key) else { return }
        let magic = installed.first { $0.id == "magic" }
        // 매직 플러그인이 켜져 있거나, 0.x에서 1.0의 자동 설치를 거치지 않고 바로 올라온 사람
        let active = magic.map { !defaults.bool(forKey: Self.disabledKey($0.id)) }
            ?? !defaults.bool(forKey: "pluginMigration.magic")
        let wanted = active ? Self.magicFeatures(in: defaults) : []
        let missing = wanted.filter { !isInstalled($0) }
        guard !missing.isEmpty else {
            if let magic {
                uninstall(magic)
                if wanted.isEmpty { onMagicRetired?() } else { onMigrated?(wanted) }
            }
            defaults.set(true, forKey: key)
            defaults.set(true, forKey: "pluginMigration.magic")
            return
        }
        // 시작할 때 하루 한 번 하는 목록 확인과 겹치면 그쪽이 끝나기를 기다린다
        for _ in 0..<60 where catalogState == .loading {
            try? await Task.sleep(for: .milliseconds(500))
        }
        if catalog.isEmpty { await refreshCatalog() }
        let entries = missing.compactMap { id in catalog.first { $0.id == id } }
        guard entries.count == missing.count else { return }  // 목록을 못 받았다: 다음 실행 때 다시 해 본다

        // 매직이 켜져 있으면 먼저 멈춘다 (박수·소리가 두 번 나거나 마이크를 둘이 잡지 않게)
        let magicWasRunning = magic?.isRunning == true
        if let magic, magicWasRunning {
            magic.deactivate()
            magic.state = .disabled
            onPluginStopped?(magic.id)
        }
        for entry in entries { await install(entry) }
        if missing.allSatisfy(isInstalled) {
            if let magic { uninstall(magic) }
            defaults.set(true, forKey: key)
            defaults.set(true, forKey: "pluginMigration.magic")
            onMigrated?(entries.map { $0.localizedName(preferred: Locale.preferredLanguages) })
        } else {
            for id in missing { if let plugin = installed.first(where: { $0.id == id }) { uninstall(plugin) } }
            if let magic, magicWasRunning { load(magic) }
        }
    }

    /// 예전 매직에서 켜 두었던 기능 → 1.3의 플러그인 ID
    nonisolated static func magicFeatures(in defaults: UserDefaults) -> [String] {
        var ids: [String] = []
        if defaults.bool(forKey: "magicLayoutEnabled") {
            ids.append("workspace")
            if let data = defaults.data(forKey: "macmagic.layoutProfile"),
               let profile = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               profile["proximityEnabled"] as? Bool == true {
                ids.append("proximity")
            }
        }
        if defaults.bool(forKey: "magicSoundsEnabled") { ids.append("eventsounds") }
        return ids
    }

    /// 나뉘거나 바뀌어 스토어에서 숨기는 플러그인과, 숨기기 시작한 앱 버전.
    /// 목록에서는 지우지 않는다: 그보다 예전 앱은 계속 설치·업데이트할 수 있다.
    nonisolated static let retiredPlugins: [String: String] = ["magic": "1.3.0"]

    nonisolated static func isRetired(_ id: String, appVersion: String) -> Bool {
        guard let since = retiredPlugins[id] else { return false }
        return AppVersion.isVersion(appVersion, atLeast: since)
    }

    /// 플러그인을 멈췄다 (끄기·지우기). 앱이 그 플러그인의 단축키를 내린다.
    @ObservationIgnored var onPluginStopped: ((String) -> Void)?

    /// 예전 매직을 새 플러그인으로 옮겼다 (설치한 플러그인 이름)
    @ObservationIgnored var onMigrated: (([String]) -> Void)?
    /// 쓰지 않던 매직 플러그인을 지웠다 (스토어에서 새 플러그인을 고르게 알린다)
    @ObservationIgnored var onMagicRetired: (() -> Void)?

    // MARK: 설치·업데이트·제거

    func entry(for plugin: InstalledPlugin) -> PluginCatalog.Entry? {
        catalog.first { $0.id == plugin.id }
    }

    func availableUpdate(for plugin: InstalledPlugin) -> PluginCatalog.Entry? {
        guard let entry = entry(for: plugin), entry.build > plugin.info.build else { return nil }
        return entry
    }

    /// 아직 설치하지 않은 목록 항목
    var notInstalled: [PluginCatalog.Entry] {
        catalog.filter { entry in !installed.contains { $0.id == entry.id } }
    }

    func isInstalled(_ id: String) -> Bool { installed.contains { $0.id == id } }

    /// - Parameter askForPermissions: 사용자가 직접 누른 설치·업데이트면 true. 끝난 뒤 필요한 권한을 안내한다.
    ///   (자동 업데이트와 0.x 매직 자동 설치는 조용히 한다)
    func install(_ entry: PluginCatalog.Entry, askForPermissions: Bool = false) async {
        guard !busy.contains(entry.id) else { return }
        busy.insert(entry.id)
        installErrors[entry.id] = nil
        defer {
            busy.remove(entry.id)
            onChange?()
        }
        do {
            var request = URLRequest(url: entry.url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                throw InstallError.download(http.statusCode)
            }
            guard let publicKey = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String else {
                throw InstallError.missingKey
            }
            try PluginPackageVerifier.verify(data, entry: entry, publicKeyBase64: publicKey)
            let unpacked = try await unpack(data)
            try finishInstall(bundleAt: unpacked, expectedID: entry.id)
            if askForPermissions, let plugin = installed.first(where: { $0.id == entry.id }), plugin.state != .disabled {
                onInstalledByUser?(plugin.info)
            }
        } catch {
            installErrors[entry.id] = Self.message(for: error)
            NSLog("Magic Notch: 플러그인 \(entry.id) 설치 실패 — \(error)")
        }
    }

    /// 압축을 풀어 둔 번들을 확인하고 Plugins 폴더로 옮긴 뒤 켠다 (꺼 둔 플러그인의 업데이트는 꺼 둔 채로)
    private func finishInstall(bundleAt source: URL, expectedID: String) throws {
        guard let info = Self.readInfo(at: source), info.id == expectedID else { throw InstallError.badBundle }
        if let problem = Self.compatibilityProblem(info, appVersion: host.appVersion) { throw InstallError.incompatible(problem) }
        if let problem = Self.codeSignatureProblem(at: source) { throw InstallError.signature(problem) }

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let destination = directory.appending(path: "\(info.id).mnplugin", directoryHint: .isDirectory)
        let existing = installed.first { $0.id == info.id }
        if FileManager.default.fileExists(atPath: destination.path) {
            // 새 inode로 바꿔 끼운다. 실행 중인 예전 코드는 지워진 파일을 계속 쓴다.
            _ = try FileManager.default.replaceItemAt(destination, withItemAt: source)
        } else {
            try FileManager.default.moveItem(at: source, to: destination)
        }
        if let old = existing?.bundleURL, old != destination {
            try? FileManager.default.removeItem(at: old)
        }
        didInstall(info, at: destination)
    }

    /// 새 번들을 제자리에 둔 뒤 목록에 반영한다
    func didInstall(_ info: InstalledPlugin.Info, at destination: URL) {
        let existing = installed.first { $0.id == info.id }
        if let existing {
            existing.info = info
            existing.bundleURL = destination
            // 꺼 둔 플러그인(불러오다 앱이 멈춰서 꺼진 것 포함)은 업데이트해도 켜지 않는다
            if defaults.bool(forKey: Self.disabledKey(info.id)) {
                existing.state = .disabled
            } else if loadedBuilds[info.id] != nil {
                existing.state = .needsRestart
            } else {
                existing.state = .running
                load(existing)
            }
        } else {
            defaults.set(false, forKey: Self.disabledKey(info.id))
            let plugin = InstalledPlugin(bundleURL: destination, info: info, state: .running)
            installed.append(plugin)
            installed.sort { $0.info.name.localizedStandardCompare($1.info.name) == .orderedAscending }
            load(plugin)
        }
    }

    func uninstall(_ plugin: InstalledPlugin) {
        plugin.deactivate()
        clearLiveActivities(of: plugin.id)
        onPluginStopped?(plugin.id)
        plugin.instance = nil
        try? FileManager.default.removeItem(at: plugin.bundleURL)
        defaults.removeObject(forKey: Self.disabledKey(plugin.id))
        installed.removeAll { $0 === plugin }
        onChange?()
    }

    /// 다시 시작해야 적용되는 업데이트가 있는지
    var needsRestart: Bool { installed.contains { $0.state == .needsRestart } }

    /// 앱을 다시 실행한다 (플러그인 업데이트 적용)
    func relaunch() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", Bundle.main.bundleURL.path]
        try? task.run()
        NSApp.terminate(nil)
    }

    // MARK: 목록

    var catalogURL: URL? {
        if let override = defaults.string(forKey: "pluginCatalogURL"), let url = URL(string: override) { return url }
        return (Bundle.main.object(forInfoDictionaryKey: "MNPluginCatalogURL") as? String).flatMap(URL.init(string:))
    }

    func refreshCatalog(installUpdates: Bool = false) async {
        guard let catalogURL, catalogState != .loading else { return }
        catalogState = .loading
        do {
            var request = URLRequest(url: catalogURL)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                throw InstallError.download(http.statusCode)
            }
            let decoded = try JSONDecoder().decode(PluginCatalog.self, from: data)
            // 예전 앱용 옛 버전이 함께 있을 수 있어서, 플러그인마다 이 앱에 맞는 가장 새 버전만 고른다
            catalog = decoded.compatibleEntries(appVersion: host.appVersion, apiVersion: MagicNotchKit.apiVersion)
                .filter { !Self.isRetired($0.id, appVersion: host.appVersion) }
            catalogState = .loaded
            defaults.set(Date(), forKey: Self.lastCatalogCheckKey)
        } catch {
            catalogState = .failed(Self.message(for: error))
            return
        }
        guard installUpdates, autoUpdate, !safeMode else { return }
        for plugin in installed {
            if let update = availableUpdate(for: plugin) { await install(update) }
        }
    }

    // MARK: 설정·메뉴

    /// 켜져 있는 플러그인의 설정 화면
    var settingsPanes: [(plugin: InstalledPlugin, pane: PluginSettingsPane)] {
        installed.filter(\.isRunning).flatMap { plugin in
            (plugin.instance?.settingsPanes ?? []).map { (plugin, $0) }
        }
    }

    /// 켜져 있는 플러그인의 메뉴 항목
    func menuItems() -> [NSMenuItem] {
        installed.filter(\.isRunning).flatMap { $0.instance?.menuItems() ?? [] }
    }

    // MARK: 파일

    /// 켜져 있는 플러그인에 파일을 넘긴다 ("다음으로 열기 → Magic Notch"). 받은 플러그인이 없는 파일을 돌려준다.
    func openFiles(_ urls: [URL]) -> [URL] {
        var remaining = urls
        for plugin in installed where plugin.isRunning {
            guard let opener = plugin.instance as? PluginFileOpening else { continue }
            let extensions = opener.openableFileExtensions
            let mine = remaining.filter { extensions.contains($0.pathExtension.lowercased()) }
            guard !mine.isEmpty else { continue }
            opener.openFiles(mine)
            remaining.removeAll { mine.contains($0) }
        }
        return remaining
    }

    /// 이 파일을 열 수 있는, 아직 설치하지 않았거나 꺼 둔 플러그인 (스토어에서 보여 줄 것)
    func catalogEntry(opening url: URL) -> PluginCatalog.Entry? {
        let ext = url.pathExtension.lowercased()
        return catalog.first { $0.fileExtensions?.contains(ext) == true }
    }

    /// 켜져 있는 플러그인이 노치 위쪽 막대(핀 왼쪽)에 두는 화면
    var notchPanels: [PluginNotchPanel] {
        installed.filter(\.isRunning).flatMap { ($0.instance as? PluginNotchPanels)?.notchPanels ?? [] }
    }

    /// 켜져 있는 플러그인이 이 파일들에 더하는 동작 (파일 트레이 오른쪽 클릭 메뉴)
    func fileActions(for urls: [URL]) -> [PluginFileAction] {
        installed.filter(\.isRunning).flatMap { ($0.instance as? PluginFileActions)?.fileActions(for: urls) ?? [] }
    }

    // MARK: 도움 함수

    private static func disabledKey(_ id: String) -> String { "pluginDisabled.\(id)" }

    enum InstallError: Error {
        case download(Int)
        case missingKey
        case unzip
        case badBundle
        case incompatible(String)
        case signature(String)
    }

    private static func message(for error: Error) -> String {
        switch error {
        case InstallError.download(let status): String(localized: "내려받지 못했습니다 (HTTP \(status))")
        case InstallError.missingKey: String(localized: "앱에 서명 확인 키가 없습니다")
        case InstallError.unzip: String(localized: "압축을 풀지 못했습니다")
        case InstallError.badBundle: String(localized: "플러그인 형식이 올바르지 않습니다")
        case InstallError.incompatible(let reason): reason
        case InstallError.signature(let reason): reason
        case is PluginPackageVerifier.Failure: String(localized: "내려받은 파일의 서명이 맞지 않습니다")
        case let error as URLError where error.code == .notConnectedToInternet: String(localized: "인터넷에 연결되어 있지 않습니다")
        default: error.localizedDescription
        }
    }

    private func unpack(_ data: Data) async throws -> URL {
        let work = FileManager.default.temporaryDirectory.appending(path: "MagicNotchPlugin-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let zip = work.appending(path: "plugin.zip")
        try data.write(to: zip)
        let output = work.appending(path: "out", directoryHint: .isDirectory)
        let status: Int32 = await withCheckedContinuation { continuation in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            task.arguments = ["-x", "-k", zip.path, output.path]
            task.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do { try task.run() } catch { continuation.resume(returning: -1) }
        }
        guard status == 0,
              let bundle = try FileManager.default.contentsOfDirectory(at: output, includingPropertiesForKeys: nil)
                .first(where: { $0.pathExtension == "mnplugin" }) else {
            throw InstallError.unzip
        }
        return bundle
    }

    /// 번들 Info.plist와 지금 언어의 InfoPlist.strings를 직접 읽는다.
    /// (Bundle(url:)은 같은 경로의 예전 번들을 기억하고 있어서 업데이트한 정보를 못 읽을 수 있다)
    static func readInfo(at url: URL) -> InstalledPlugin.Info? {
        let contents = url.appending(path: "Contents", directoryHint: .isDirectory)
        guard let plist = NSDictionary(contentsOf: contents.appending(path: "Info.plist")) as? [String: Any],
              let id = plist["MNPluginID"] as? String,
              let bundleIdentifier = plist["CFBundleIdentifier"] as? String else { return nil }
        let resources = contents.appending(path: "Resources", directoryHint: .isDirectory)
        let languages = ((try? FileManager.default.contentsOfDirectory(atPath: resources.path)) ?? [])
            .filter { $0.hasSuffix(".lproj") }
            .map { String($0.dropLast(6)) }
        var localized: [String: String] = [:]
        if let language = Bundle.preferredLocalizations(from: languages).first {
            let strings = resources.appending(path: "\(language).lproj/InfoPlist.strings")
            localized = (NSDictionary(contentsOf: strings) as? [String: String]) ?? [:]
        }
        func text(_ key: String) -> String? { localized[key] ?? plist[key] as? String }
        return InstalledPlugin.Info(
            id: id,
            bundleIdentifier: bundleIdentifier,
            name: text("CFBundleDisplayName") ?? text("CFBundleName") ?? id,
            summary: text("MNPluginSummary") ?? "",
            symbol: plist["MNPluginSymbol"] as? String ?? "puzzlepiece.extension",
            version: plist["CFBundleShortVersionString"] as? String ?? "?",
            build: Int(plist["CFBundleVersion"] as? String ?? "") ?? 0,
            apiVersion: plist["MNPluginAPIVersion"] as? Int ?? 0,
            minimumAppVersion: plist["MNPluginMinimumAppVersion"] as? String ?? "0",
            permissions: plist["MNPluginPermissions"] as? [String] ?? [],
            tryIt: text("MNPluginTryIt"),
            tryItEvent: plist["MNPluginTryItEvent"] as? String
        )
    }

    static func compatibilityProblem(_ info: InstalledPlugin.Info, appVersion: String) -> String? {
        if info.apiVersion != MagicNotchKit.apiVersion {
            return String(localized: "이 버전의 Magic Notch와 맞지 않는 플러그인입니다")
        }
        if !AppVersion.isVersion(appVersion, atLeast: info.minimumAppVersion) {
            return String(localized: "Magic Notch \(info.minimumAppVersion) 이상이 필요합니다")
        }
        return nil
    }

    /// 앱과 같은 Team ID로 서명했는지 (서명이 없는 개발용 앱이면 확인하지 않는다)
    static func codeSignatureProblem(at url: URL) -> String? {
        guard let team = hostTeamIdentifier else { return nil }
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code else {
            return String(localized: "서명을 읽을 수 없습니다")
        }
        var requirement: SecRequirement?
        let text = "anchor apple generic and certificate leaf[subject.OU] = \"\(team)\""
        guard SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess else {
            return String(localized: "서명을 확인할 수 없습니다")
        }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
        guard SecStaticCodeCheckValidityWithErrors(code, flags, requirement, nil) == errSecSuccess else {
            return String(localized: "Magic Notch 개발자가 서명한 플러그인이 아닙니다")
        }
        return nil
    }

    private static let hostTeamIdentifier: String? = {
        var code: SecCode?
        var staticCode: SecStaticCode?
        var info: CFDictionary?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode,
              SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let dictionary = info as? [String: Any] else { return nil }
        return dictionary[kSecCodeInfoTeamIdentifier as String] as? String
    }()
}
