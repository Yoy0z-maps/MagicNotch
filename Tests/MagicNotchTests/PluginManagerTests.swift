import AppKit
import Foundation
import MagicNotchKit
import Testing
@testable import MagicNotch

@MainActor
private final class FakePlugin: NSObject, MagicNotchPlugin {
    var running = false
    var starts = 0
    init(host: any PluginHost) {}
    func start() { running = true; starts += 1 }
    func stop() { running = false }
    func menuItems() -> [NSMenuItem] { [NSMenuItem(title: "fake", action: nil, keyEquivalent: "")] }
}

/// 실제 번들·네트워크 없이 플러그인을 켜고 끄고 업데이트하는 규칙만 확인한다
@MainActor
@Suite(.serialized) final class PluginManagerTests {
    private let manager: PluginManager
    private let fake: FakePlugin
    private let bundle: URL
    private let suiteName = "app.magicnotch.pluginmanagertests"   // 이름이 매번 다르면 설정 파일이 쌓인다

    init() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PluginManagerTests-\(UUID().uuidString)")
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        let host = SnapshotPluginHost(appVersion: "9.0.0")
        let fake = FakePlugin(host: host)
        manager = PluginManager(host: host, directory: directory, defaults: defaults)
        manager.instanceLoader = { _ in fake }
        self.fake = fake
        bundle = directory.appending(path: "fake.mnplugin")
    }

    deinit { UserDefaults.standard.removePersistentDomain(forName: suiteName) }

    private func install(build: Int) {
        manager.didInstall(InstalledPlugin.Info(id: "fake", bundleIdentifier: "x.fake", name: "Fake", summary: "", symbol: "star",
                                                version: "1.\(build)", build: build, apiVersion: 1, minimumAppVersion: "1.0.0",
                                                permissions: []), at: bundle)
    }

    private var plugin: InstalledPlugin { manager.installed[0] }

    @Test func updateKeepsRunningPluginUsable() {
        install(build: 1)
        #expect(plugin.state == .running && fake.running)
        install(build: 2)
        // 예전 코드가 계속 돌고, 메뉴도 그대로 보인다
        #expect(plugin.state == .needsRestart && plugin.isRunning && fake.running)
        #expect(manager.menuItems().count == 1)

        manager.setEnabled(plugin, false)
        #expect(plugin.state == .disabled && !fake.running && manager.menuItems().isEmpty)
        manager.setEnabled(plugin, true)
        // 다시 켜도 새 버전은 아직 적용되지 않았다
        #expect(plugin.state == .needsRestart && plugin.isRunning && fake.running && fake.starts == 2)
        manager.stopAll()
        #expect(!fake.running)
    }

    @Test func updateKeepsDisabledPluginDisabled() {
        install(build: 1)
        manager.setEnabled(plugin, false)
        install(build: 2)
        #expect(plugin.state == .disabled && plugin.info.build == 2 && !fake.running && fake.starts == 1)
        #expect(!manager.needsRestart)
        manager.setEnabled(plugin, true)
        #expect(plugin.state == .needsRestart && fake.running)
    }

    @Test func uninstallAfterUpdateStopsOldCode() {
        install(build: 1)
        install(build: 2)
        manager.uninstall(plugin)
        #expect(!fake.running && manager.installed.isEmpty)
        // 지웠다가 다시 설치하면 다시 시작해야 쓸 수 있다
        install(build: 2)
        #expect(plugin.state == .needsRestart && !plugin.isRunning && !fake.running)
        manager.setEnabled(plugin, false)
        manager.setEnabled(plugin, true)
        #expect(plugin.state == .needsRestart && !plugin.isRunning)
    }
}
