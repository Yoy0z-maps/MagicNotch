#if DEBUG
import AppKit
import MagicNotchCore
import MagicNotchKit
import SwiftUI

/// MagicNotch --plugin-check <플러그인 폴더> [그림 폴더]
/// 실제 앱과 같은 방법(서명 확인 → 번들 불러오기 → 주 클래스)으로 플러그인을 불러와 보고, 설정 화면을 PNG로 그린다.
/// 플러그인을 켜지는(start) 않는다: 단축키·마이크·블루투스를 건드리지 않는다.
@MainActor
enum PluginCheck {
    /// 켜서 단축키를 확인해도 되는 플러그인 → 맡기는 단축키 수
    private static let shortcutsWhenStarted = ["compress": 1, "convert": 1, "keyclean": 1, "stopwatch": 2,
                                               "systemmonitor": 1, "battery": 1, "keepawake": 1]

    static func run(directory: URL, output: URL?) -> Int32 {
        let host = SnapshotPluginHost()
        let urls = ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "mnplugin" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        var failures = 0
        for url in urls {
            print("■ \(url.lastPathComponent)")
            guard let info = PluginManager.readInfo(at: url) else {
                print("  ✗ Info.plist를 읽지 못함"); failures += 1; continue
            }
            print("  이름 \(info.name) · \(info.version) (\(info.build)) · API \(info.apiVersion) · 최소 앱 \(info.minimumAppVersion)")
            if let problem = PluginManager.compatibilityProblem(info, appVersion: host.appVersion) {
                print("  ✗ 호환성: \(problem)"); failures += 1; continue
            }
            if let problem = PluginManager.codeSignatureProblem(at: url) {
                print("  ✗ 서명: \(problem)"); failures += 1; continue
            }
            guard let bundle = Bundle(url: url) else { print("  ✗ 번들을 열지 못함"); failures += 1; continue }
            do {
                try bundle.loadAndReturnError()
            } catch {
                print("  ✗ 불러오기: \(error)"); failures += 1; continue
            }
            guard let type = bundle.principalClass as? any MagicNotchPlugin.Type else {
                print("  ✗ 주 클래스가 MagicNotchPlugin이 아님"); failures += 1; continue
            }
            let plugin = type.init(host: host)
            // 켜도 실제 데이터·화면·시스템 설정을 건드리지 않는 플러그인만 잠깐 켜서, 단축키를 앱에 맡기는지 본다
            // (캡처는 실제 앱과 같은 임시 폴더를 비우고, 메뉴 막대 정리는 메뉴 막대에 아이콘을 넣고, 메모는 실제 메모를 읽고, 작업 공간은 박수 감지로 마이크를 켜서 켜지 않는다)
            if let expected = shortcutsWhenStarted[info.id] {
                plugin.start()
                let ids = host.shortcuts.keys.filter { $0.hasPrefix(info.id + ".") }.sorted()
                plugin.stop()
                let left = host.shortcuts.keys.filter { $0.hasPrefix(info.id + ".") }
                if ids.count == expected && left.isEmpty {
                    print("  ✓ 켜면 단축키 \(ids.count)개를 앱에 맡기고, 끄면 내림: \(ids.joined(separator: ", "))")
                } else {
                    print("  ✗ 단축키: 켰을 때 \(ids) (기대 \(expected)개), 끈 뒤 남음 \(left.sorted())"); failures += 1
                }
            }
            // 메뉴 막대 친구: 켜면 마법봉 자리 그림이 움직이고, 끄면 되돌린다
            if info.id == "buddy" {
                plugin.start()
                let first = host.menuBarIcons[info.id]
                RunLoop.main.run(until: Date().addingTimeInterval(0.7))
                let second = host.menuBarIcons[info.id]
                plugin.stop()
                RunLoop.main.run(until: Date().addingTimeInterval(0.3))
                if first != nil, second != nil, first !== second, host.menuBarIcons[info.id] == nil {
                    print("  ✓ 켜면 마법봉 자리 그림이 움직이고, 끄면 마법봉으로 되돌림")
                } else {
                    print("  ✗ 마법봉 자리 그림: 처음 \(first != nil), 바뀜 \(first !== second), 끈 뒤 남음 \(host.menuBarIcons[info.id] != nil)"); failures += 1
                }
            }
            let panes = plugin.settingsPanes
            print("  ✓ 불러옴 · 설정 화면 \(panes.map { "\($0.id)(\($0.title))" }.joined(separator: ", "))")
            print("  메뉴 \(plugin.menuItems().map { item in item.title + (item.submenu.map { " [\($0.items.filter { !$0.isSeparatorItem }.count)]" } ?? "") })")
            if let output {
                try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
                // 디버그 빌드 플러그인은 예시 그림을 더 그릴 수 있다
                let selector = NSSelectorFromString("debugRenderSamples:")
                if let object = plugin as? NSObject, object.responds(to: selector) {
                    object.perform(selector, with: output as NSURL)
                    print("  예시 그림 → \(output.path)")
                }
                for pane in panes {
                    Snapshotter.renderView(pane.content().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top),
                                           size: CGSize(width: 560, height: 900),
                                           to: output.appending(path: "plugin-\(pane.id).png"))
                }
            }
        }
        print(failures == 0 ? "모두 통과 (\(urls.count)개)" : "실패 \(failures)개")
        return failures == 0 ? 0 : 1
    }

    /// MagicNotch --plugin-install-check <catalog.json 주소>
    /// 앱의 설치 과정(목록 → 내려받기 → 크기·SHA-256·Ed25519 확인 → 압축 풀기 → 코드 서명 확인 → 불러오기)을
    /// 임시 폴더·임시 설정으로 해 본다. 플러그인을 켜지는 않는다.
    static func runInstall(catalog: URL) async -> Int32 {
        let suite = "app.magicnotch.plugininstallcheck"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defaults.set(catalog.absoluteString, forKey: "pluginCatalogURL")
        let folder = FileManager.default.temporaryDirectory.appending(path: "magicnotch-plugin-install-\(UUID().uuidString)")
        defer {
            try? FileManager.default.removeItem(at: folder)
            defaults.removePersistentDomain(forName: suite)
        }
        let manager = PluginManager(host: SnapshotPluginHost(), directory: folder, defaults: defaults)
        manager.startsPlugins = false
        await manager.refreshCatalog()
        print("목록: \(manager.catalogState) · \(manager.catalog.map { "\($0.id) \($0.version)" })")
        var failures = manager.catalog.isEmpty ? 1 : 0
        // 앱 버전이 낮으면 그 버전에서 못 쓰는 버전(예: 1.3.0이 필요한 캡처 1.1.0)은 목록에 보이지 않아야 한다.
        // 목록에 예전 앱용 옛 버전이 함께 있으면 그 버전이 보인다.
        let newer = manager.catalog.filter { !AppVersion.isVersion("1.1.0", atLeast: $0.minimumAppVersion) }
        if !newer.isEmpty {
            let oldFolder = folder.appending(path: "old-app")
            let old = PluginManager(host: SnapshotPluginHost(appVersion: "1.1.0"), directory: oldFolder, defaults: defaults)
            old.startsPlugins = false
            await old.refreshCatalog()
            let ok = old.catalog.allSatisfy { AppVersion.isVersion("1.1.0", atLeast: $0.minimumAppVersion) }
                && Set(old.catalog.map(\.id)).count == old.catalog.count
                && newer.allSatisfy { entry in !old.catalog.contains { $0.id == entry.id && $0.version == entry.version } }
            print(ok ? "  ✓ 1.1.0 앱 목록: \(old.catalog.map { "\($0.id) \($0.version)" }) (새 버전 \(newer.count)개는 숨김)"
                     : "  ✗ 1.1.0 앱 목록: \(old.catalog.map { "\($0.id) \($0.version) (앱 \($0.minimumAppVersion)+)" })")
            if !ok { failures += 1 }
        }
        // 권한 안내는 사용자가 직접 설치할 때만 (아래 설치는 자동 설치처럼 조용히 해야 한다)
        var announced: [String] = []
        manager.onInstalledByUser = { announced.append($0.id) }
        for entry in manager.catalog {
            await manager.install(entry)
            if let error = manager.installErrors[entry.id] {
                print("  ✗ \(entry.id): \(error)"); failures += 1
            } else if let plugin = manager.installed.first(where: { $0.id == entry.id }) {
                print("  ✓ \(entry.id): \(plugin.state) · \(plugin.instance.map { String(describing: type(of: $0)) } ?? "-")")
                if plugin.state != .running || plugin.instance == nil { failures += 1 }
            } else {
                print("  ✗ \(entry.id): 설치 목록에 없음"); failures += 1
            }
        }
        if announced.isEmpty {
            print("  ✓ 조용한 설치에서는 권한 안내 없음")
        } else {
            print("  ✗ 조용한 설치인데 권한 안내: \(announced)"); failures += 1
        }
        if let entry = manager.catalog.first(where: { $0.id == "capture" }) ?? manager.catalog.first {
            await manager.install(entry, askForPermissions: true)
            let info = manager.installed.first { $0.id == entry.id }?.info
            let asked = info.map { PluginSetupPermission.setup(from: $0.permissions).map(\.rawValue) } ?? []
            let later = info.map { PluginSetupPermission.later(from: $0.permissions) } ?? []
            let ok = announced == [entry.id]
            print(ok ? "  ✓ 직접 설치 → 권한 안내: \(entry.id) · 바로 묻기 \(asked) · 쓸 때 macOS가 묻기 \(later)"
                     : "  ✗ 직접 설치인데 권한 안내 없음: \(announced)")
            if !ok { failures += 1 }
        }
        // 스토어 소개가 목록에 들어 있는지
        for entry in manager.catalog {
            let shots = entry.screenshots?.count ?? 0
            let ok = entry.localizedDescription(preferred: ["en"]) != nil && shots > 0
                && (entry.screenshots ?? []).allSatisfy { $0.localizedCaption(preferred: ["ja"]) != nil }
            print(ok ? "  ✓ \(entry.id) 스토어 소개 · 그림 \(shots)장" : "  ✗ \(entry.id) 스토어 소개가 없음")
            if !ok { failures += 1 }
        }
        // 압축 플러그인: 파일 열기·파일 트레이 동작 (없는 경로라 실제로는 아무 일도 하지 않는다)
        if manager.isInstalled("compress") {
            let fake = URL(filePath: "/nonexistent/magicnotch-check/a.zip")
            let actions = manager.fileActions(for: [fake]).map(\.id)
            let handled = manager.openFiles([fake, URL(filePath: "/nonexistent/a.txt")])
            let store = manager.catalogEntry(opening: URL(filePath: "/x/y.7z"))?.id
            let ok = actions.contains("compress.zip") && actions.contains("compress.extract")
                && handled.map(\.lastPathComponent) == ["a.txt"] && store == "compress"
            print(ok ? "  ✓ 압축: 파일 동작 \(actions), 다음으로 열기 처리, .7z → \(store ?? "-")"
                     : "  ✗ 압축 파일 처리: \(actions) \(handled) \(store ?? "-")")
            if !ok { failures += 1 }
        }
        // 노치 화면이 있는 플러그인: 위쪽 막대 버튼 (켜지 않았으므로 실제 메모 파일 등은 읽지 않는다)
        let panelPlugins = ["memo", "keepawake", "stopwatch", "systemmonitor", "battery", "keyclean"]
            .filter { manager.isInstalled($0) }
        if !panelPlugins.isEmpty {
            let panels = manager.notchPanels.map(\.id)
            let ok = Set(panels) == Set(panelPlugins)
            print(ok ? "  ✓ 노치 버튼 \(panels)" : "  ✗ 노치 버튼: \(panels), 기대 \(panelPlugins)")
            if !ok { failures += 1 }
        }
        // 파일 변환 플러그인: 파일 트레이 동작 (없는 경로라 실제로는 아무 일도 하지 않는다)
        if manager.isInstalled("convert") {
            let photo = manager.fileActions(for: [URL(filePath: "/nonexistent/magicnotch-check/a.heic")]).map(\.id)
            let video = manager.fileActions(for: [URL(filePath: "/nonexistent/magicnotch-check/b.mov")]).map(\.id)
            let ok = photo.contains("convert.jpg") && photo.contains("convert.png")
                && video.contains("convert.mp4") && video.contains("convert.gif")
            print(ok ? "  ✓ 파일 변환: 사진 \(photo), 동영상 \(video)" : "  ✗ 파일 변환 동작: \(photo) \(video)")
            if !ok { failures += 1 }
        }
        // 위조한 zip은 거부해야 한다
        if var forged = manager.catalog.first {
            forged.sha256 = String(repeating: "0", count: 64)
            await manager.install(forged)
            let rejected = manager.installErrors[forged.id] != nil
            print(rejected ? "  ✓ 위조한 항목 거부: \(manager.installErrors[forged.id] ?? "")" : "  ✗ 위조한 항목을 받아들임")
            if !rejected { failures += 1 }
        }
        // 1.3 스토어에는 나뉜 매직이 보이지 않는다
        let retiredHidden = !manager.catalog.contains { PluginManager.retiredPlugins[$0.id] != nil }
        print(retiredHidden ? "  ✓ 1.3 스토어에 매직이 보이지 않음" : "  ✗ 1.3 스토어에 매직이 보임")
        if !retiredHidden { failures += 1 }
        // 예전 매직 사용자 → 1.3의 새 플러그인으로 옮기기 (임시 폴더·임시 설정, 플러그인은 켜지 않는다)
        func sandbox(_ name: String, _ setup: (UserDefaults) -> Void) -> (URL, UserDefaults, String) {
            let suiteName = suite + "." + name
            let suiteDefaults = UserDefaults(suiteName: suiteName)!
            suiteDefaults.removePersistentDomain(forName: suiteName)
            suiteDefaults.set(catalog.absoluteString, forKey: "pluginCatalogURL")
            setup(suiteDefaults)
            return (folder.appending(path: name), suiteDefaults, suiteName)
        }
        /// 1.2 앱으로 매직 플러그인을 설치해 둔다
        func installMagicWithOldApp(_ directory: URL, _ suiteDefaults: UserDefaults) async -> Bool {
            let old = PluginManager(host: SnapshotPluginHost(appVersion: "1.2.0"), directory: directory, defaults: suiteDefaults)
            old.startsPlugins = false
            await old.refreshCatalog()
            guard let magic = old.catalog.first(where: { $0.id == "magic" }) else { return false }
            await old.install(magic)
            return old.isInstalled("magic")
        }
        func upgradedManager(_ directory: URL, _ suiteDefaults: UserDefaults) -> PluginManager {
            let manager = PluginManager(host: SnapshotPluginHost(), directory: directory, defaults: suiteDefaults)
            manager.startsPlugins = false
            manager.start()
            return manager
        }
        func report(_ ok: Bool, _ pass: String, _ fail: String) {
            print(ok ? "  ✓ \(pass)" : "  ✗ \(fail)")
            if !ok { failures += 1 }
        }
        let newIDs = ["workspace", "proximity", "eventsounds"]
        do {
            // (가) 0.x에서 바로 올라온 사람: 앱 배치·iPhone 근접·사운드를 모두 켜 두었다
            let (dir, suiteDefaults, suiteName) = sandbox("migration") {
                $0.set(true, forKey: "magicLayoutEnabled")
                $0.set(true, forKey: "magicSoundsEnabled")
                $0.set(try? JSONSerialization.data(withJSONObject: ["proximityEnabled": true]), forKey: "macmagic.layoutProfile")
            }
            defer { suiteDefaults.removePersistentDomain(forName: suiteName) }
            let migrating = upgradedManager(dir, suiteDefaults)
            var announced: [String] = []
            migrating.onMigrated = { announced = $0 }
            await migrating.migrateBuiltInFeatures()
            let ok = newIDs.allSatisfy(migrating.isInstalled) && !migrating.isInstalled("magic")
                && suiteDefaults.bool(forKey: "pluginMigration.magicSplit") && announced.count == 3
            announced = []
            await migrating.migrateBuiltInFeatures()   // 두 번째는 아무것도 하지 않아야 한다
            report(ok && announced.isEmpty, "0.x 매직 사용자 → 새 플러그인 3개: \(migrating.installed.map(\.id))",
                   "0.x 매직 사용자 옮기기 실패: \(migrating.installed.map(\.id)) · \(announced)")
        }
        do {
            // (나) 1.2에서 매직 플러그인으로 소리만 쓰던 사람 → 이벤트 사운드만 설치하고 매직은 지운다
            let (dir, suiteDefaults, suiteName) = sandbox("magicplugin") {
                $0.set(true, forKey: "magicSoundsEnabled")
                $0.set(true, forKey: "pluginMigration.magic")
            }
            defer { suiteDefaults.removePersistentDomain(forName: suiteName) }
            let hadMagic = await installMagicWithOldApp(dir, suiteDefaults)
            let migrating = upgradedManager(dir, suiteDefaults)
            var announced: [String] = []
            migrating.onMigrated = { announced = $0 }
            await migrating.migrateBuiltInFeatures()
            let ids = migrating.installed.map(\.id)
            report(hadMagic && ids == ["eventsounds"] && announced.count == 1,
                   "1.2 매직 플러그인 사용자 → \(ids), 매직 지움",
                   "1.2 매직 플러그인 사용자 옮기기 실패: 설치 \(hadMagic) · \(ids) · \(announced)")
        }
        do {
            // (다) 매직 플러그인을 꺼 두었던 사람 → 아무것도 설치하지 않고 매직만 지운 뒤 알린다
            let (dir, suiteDefaults, suiteName) = sandbox("magicoff") {
                $0.set(true, forKey: "magicLayoutEnabled")
                $0.set(true, forKey: "pluginMigration.magic")
            }
            defer { suiteDefaults.removePersistentDomain(forName: suiteName) }
            let hadMagic = await installMagicWithOldApp(dir, suiteDefaults)
            suiteDefaults.set(true, forKey: "pluginDisabled.magic")
            let migrating = upgradedManager(dir, suiteDefaults)
            var retired = false
            migrating.onMagicRetired = { retired = true }
            await migrating.migrateBuiltInFeatures()
            report(hadMagic && migrating.installed.isEmpty && retired,
                   "꺼 둔 매직 플러그인 → 지우고 스토어 안내", "꺼 둔 매직 플러그인 처리 실패: \(migrating.installed.map(\.id))")
        }
        do {
            // (라) 매직을 쓰지 않던 사람 → 아무것도 하지 않는다
            let (dir, suiteDefaults, suiteName) = sandbox("nomagic") { _ in }
            defer { suiteDefaults.removePersistentDomain(forName: suiteName) }
            let plain = upgradedManager(dir, suiteDefaults)
            var told = false
            plain.onMigrated = { _ in told = true }
            plain.onMagicRetired = { told = true }
            await plain.migrateBuiltInFeatures()
            report(plain.installed.isEmpty && !told, "매직을 안 쓰던 사용자는 아무것도 설치하지 않음",
                   "매직을 안 쓰던 사용자에게 설치함: \(plain.installed.map(\.id))")
        }
        print(failures == 0 ? "설치 점검 통과" : "설치 점검 실패 \(failures)개")
        return failures == 0 ? 0 : 1
    }

    /// MagicNotch --store-check <catalog.json 주소> <그림 폴더>
    /// 임시 폴더·임시 설정으로 플러그인 스토어 창을 그려 본다 (압축 플러그인은 설치한 상태로)
    static func runStore(catalog: URL, output: URL) async -> Int32 {
        let suite = "app.magicnotch.storecheck"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defaults.set(catalog.absoluteString, forKey: "pluginCatalogURL")
        let sandbox = FileManager.default.temporaryDirectory.appending(path: "magicnotch-store-\(UUID().uuidString)")
        defer {
            try? FileManager.default.removeItem(at: sandbox)
            defaults.removePersistentDomain(forName: suite)
        }
        try? FileManager.default.createDirectory(at: sandbox, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let services = AppServices(sandboxDirectory: sandbox, defaults: defaults)
        services.plugins.startsPlugins = false
        await services.plugins.refreshCatalog()
        if let compress = services.plugins.catalog.first(where: { $0.id == "compress" }) {
            await services.plugins.install(compress)
        }
        let model = PluginStoreModel()
        // 화면 밖 창은 창 배경과 선택 표시가 그려지지 않아, 밝은 모드로만 찍는다 (글자 확인용)
        let shots: [(String, String, PluginStoreModel.Filter, String, CGFloat)] = [
            ("store-compress", "compress", .all, "", 640),
            ("store-capture", "capture", .all, "", 640),
            ("store-search", "windowsnap", .all, "창", 640),
            ("store-installed", "compress", .installed, "", 640),
        ]
        for (name, selection, filter, query, height) in shots {
            model.filter = filter
            model.query = query
            model.selection = selection
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 960, height: height),
                                  styleMask: [.titled, .closable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            window.title = String(localized: "플러그인 스토어")
            window.toolbarStyle = .unified
            window.appearance = NSAppearance(named: .aqua)
            window.contentViewController = NSHostingController(rootView: PluginStoreView(services: services, model: model))
            window.setContentSize(NSSize(width: 960, height: height))
            Snapshotter.captureWindow(window, to: output.appending(path: "\(name).png"))
            window.close()
        }
        // 소개 전체 (창은 화면 높이로 잘리므로 소개 화면만 길게 그린다)
        if let entry = services.plugins.catalog.first(where: { $0.id == "compress" }) {
            let item = StoreItem(id: entry.id, entry: entry, installed: services.plugins.installed.first { $0.id == entry.id })
            Snapshotter.renderView(PluginDetailView(item: item, services: services, languages: Bundle.main.preferredLocalizations)
                                    .environment(\.colorScheme, .light).background(Color.white),
                                   size: CGSize(width: 720, height: 1900), to: output.appending(path: "store-detail-full.png"))
        }
        print("스토어 그림 → \(output.path)")
        return 0
    }
}
#endif
