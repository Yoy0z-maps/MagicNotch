import Foundation
import MagicNotchCore

/// 앱 이름이 MMNotch였을 때 저장된 설정과 데이터를 Magic Notch로 옮긴다.
/// 서비스들이 설정·파일을 읽기 전에 실행해야 한다. 암호화 키는 `KeychainKeyProvider`가 옮긴다.
enum LegacyMigration {
    static let oldBundleID = "app.mmnotch.MMNotch"
    static let oldFolderName = "MMNotch"
    private static let defaultsFlag = "migratedFromMMNotch"

    static func run() {
        migrateDefaults()
        moveDataFolder()
    }

    /// 예전 앱의 UserDefaults 값을 새 앱으로 복사 (한 번만, 이미 있는 값은 건드리지 않음)
    private static func migrateDefaults() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: defaultsFlag) else { return }
        if let old = defaults.persistentDomain(forName: oldBundleID) {
            for (key, value) in old where defaults.object(forKey: key) == nil {
                defaults.set(value, forKey: key)
            }
            NSLog("Magic Notch: 예전 설정 \(old.count)개를 가져왔습니다")
        }
        defaults.set(true, forKey: defaultsFlag)
    }

    /// ~/Library/Application Support/MMNotch → MagicNotch (새 폴더가 아직 없을 때만)
    private static func moveDataFolder() {
        let fileManager = FileManager.default
        let newFolder = ClipboardRepository.defaultDirectory()
        let oldFolder = newFolder.deletingLastPathComponent().appending(path: oldFolderName, directoryHint: .isDirectory)
        guard fileManager.fileExists(atPath: oldFolder.path),
              !fileManager.fileExists(atPath: newFolder.path) else { return }
        do {
            try fileManager.moveItem(at: oldFolder, to: newFolder)
            NSLog("Magic Notch: 데이터 폴더를 \(newFolder.path)로 옮겼습니다")
        } catch {
            NSLog("Magic Notch: 데이터 폴더를 옮기지 못했습니다 — \(error)")
        }
    }
}
