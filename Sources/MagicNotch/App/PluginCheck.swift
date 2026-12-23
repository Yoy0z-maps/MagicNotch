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
        // 앱 버전이 낮으면 그 버전에서 못 쓰는 플러그인(예: 1.2.0이 필요한 메모)은 목록에 보이지 않아야 한다
        let newer = manager.catalog.filter { !AppVersion.isVersion("1.1.0", atLeast: $0.minimumAppVersion) }.map(\.id)
        if !newer.isEmpty {
            let oldFolder = folder.appending(path: "old-app")
            let old = PluginManager(host: SnapshotPluginHost(appVersion: "1.1.0"), directory: oldFolder, defaults: defaults)
            old.startsPlugins = false
            await old.refreshCatalog()
            let hidden = newer.allSatisfy { id in !old.catalog.contains { $0.id == id } }
            print(hidden ? "  ✓ 1.1.0 앱에는 보이지 않음: \(newer)" : "  ✗ 1.1.0 앱에 보임: \(old.catalog.map(\.id))")
            if !hidden { failures += 1 }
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
        // 메모 플러그인: 노치 위쪽 막대 버튼 (켜지 않았으므로 실제 메모 파일은 읽지 않는다)
        if manager.isInstalled("memo") {
            let panels = manager.notchPanels.map(\.id)
            let ok = panels == ["memo"]
            print(ok ? "  ✓ 메모: 노치 버튼 \(panels)" : "  ✗ 메모 노치 버튼: \(panels)")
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
        // 0.x에서 매직을 켜 두었던 사용자 → 매직 플러그인 자동 설치
        do {
            let folder2 = folder.appending(path: "migration")
            let suite2 = suite + ".migration"
            let defaults2 = UserDefaults(suiteName: suite2)!
            defaults2.removePersistentDomain(forName: suite2)
            defaults2.set(catalog.absoluteString, forKey: "pluginCatalogURL")
            defaults2.set(true, forKey: "magicLayoutEnabled")
            defer { defaults2.removePersistentDomain(forName: suite2) }
            let migrating = PluginManager(host: SnapshotPluginHost(), directory: folder2, defaults: defaults2)
            migrating.startsPlugins = false
            var announced: String?
            migrating.onMigrated = { announced = $0 }
            await migrating.migrateBuiltInFeatures()
            let ok = migrating.isInstalled("magic") && defaults2.bool(forKey: "pluginMigration.magic") && announced != nil
            await migrating.migrateBuiltInFeatures()   // 두 번째는 아무것도 하지 않아야 한다
            print(ok ? "  ✓ 0.x 매직 사용자 자동 설치: \(announced ?? "")" : "  ✗ 0.x 매직 사용자 자동 설치 실패")
            if !ok { failures += 1 }
            // 매직을 쓰지 않던 사용자는 설치하지 않는다
            let folder3 = folder.appending(path: "nomagic")
            let suite3 = suite + ".nomagic"
            let defaults3 = UserDefaults(suiteName: suite3)!
            defaults3.removePersistentDomain(forName: suite3)
            defaults3.set(catalog.absoluteString, forKey: "pluginCatalogURL")
            defer { defaults3.removePersistentDomain(forName: suite3) }
            let plain = PluginManager(host: SnapshotPluginHost(), directory: folder3, defaults: defaults3)
            plain.startsPlugins = false
            await plain.migrateBuiltInFeatures()
            let skipped = !plain.isInstalled("magic")
            print(skipped ? "  ✓ 매직을 안 쓰던 사용자는 설치하지 않음" : "  ✗ 매직을 안 쓰던 사용자에게도 설치함")
            if !skipped { failures += 1 }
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
