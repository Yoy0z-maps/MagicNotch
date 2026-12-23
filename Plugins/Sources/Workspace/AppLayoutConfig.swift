import Foundation

// MARK: - Placement region

/// The area of the screen that a window should occupy.
/// Raw values are stored in settings (kept from MacMagic), so they never change. UI text is `displayName`.
enum PlacementRegion: String, Codable, CaseIterable {
    case leftHalf    = "왼쪽 절반"
    case rightHalf   = "오른쪽 절반"
    case topHalf     = "위쪽 절반"
    case bottomHalf  = "아래쪽 절반"
    case fullScreen  = "전체화면"

    var displayName: String {
        switch self {
        case .leftHalf: L("왼쪽 절반")
        case .rightHalf: L("오른쪽 절반")
        case .topHalf: L("위쪽 절반")
        case .bottomHalf: L("아래쪽 절반")
        case .fullScreen: L("전체화면")
        }
    }
}

// MARK: - App placement entry

/// Describes where a single app's window should be placed.
///
/// Three name fields are needed because macOS uses different identifiers in
/// different APIs:
/// - `bundleName`   → `tell application "..."` in AppleScript (CFBundleName)
/// - `processName`  → `tell process "..."` via System Events (CFBundleExecutable)
/// - `displayName`  → label shown in the Preferences UI only
struct AppPlacement: Codable, Identifiable {
    var id: UUID = UUID()
    var displayName: String   // UI에 보이는 이름 (예: "Safari")
    var bundleName: String    // AppleScript `tell application "..."` 이름
    var processName: String   // System Events `tell process "..."` 이름
    var screenIndex: Int      // NSScreen.screens 인덱스 (0 = 주 디스플레이)
    var region: PlacementRegion
    var isEnabled: Bool = true

    /// Returns `screenIndex` if it is within bounds, otherwise 0 (main display).
    /// Prevents crashes when a display is disconnected after saving the profile.
    func safeScreenIndex(screenCount: Int) -> Int {
        screenIndex < screenCount ? screenIndex : 0
    }
}

// MARK: - Layout profile

/// The complete user-configured layout, persisted as JSON in UserDefaults.
struct LayoutProfile: Codable {
    var placements: [AppPlacement]
    /// Path to an audio file played when the double-clap is detected. `nil` = silent.
    var triggerSoundPath: String?
    var clapEnabled: Bool = true
    /// RMS amplitude threshold for clap detection (0 = very sensitive, 1 = not sensitive).
    var clapThreshold: Float = 0.3
    /// 예전 매직의 근접 감지 설정. 작업 공간은 쓰지 않는다 (iPhone 근접 감지 플러그인이 따로 가져간다).
    /// 저장본을 다시 쓸 때 지워지지 않게 그대로 읽고 쓴다.
    var proximityEnabled: Bool = false
    /// CBPeripheral.identifier UUID string of the registered phone.
    var registeredDeviceID: String?
    /// Human-readable name of the registered phone (display only).
    var registeredDeviceName: String?
    /// Magic Notch: 카메라로 양손을 모았다 벌리면 배치 (mac-magic gesture_watcher.py 이식)
    var gestureEnabled: Bool = false

    /// 처음 쓰는 사람의 예시: 모든 Mac에 있는 앱 두 개를 나란히 (설정에서 바꾼다)
    static let defaultProfile = LayoutProfile(
        placements: [
            AppPlacement(displayName: "Safari", bundleName: "Safari", processName: "Safari",
                         screenIndex: 0, region: .leftHalf),
            AppPlacement(displayName: "Notes", bundleName: "Notes", processName: "Notes",
                         screenIndex: 0, region: .rightHalf),
        ],
        triggerSoundPath: nil,
        clapEnabled: true,
        clapThreshold: 0.3
    )

    // MARK: Persistence

    static let udKey = "macmagic.layoutProfile"

    /// Loads the saved profile from UserDefaults, falling back to `defaultProfile`
    /// if no data exists or decoding fails.
    /// Magic Notch: 처음 실행이면 MacMagic 앱에 저장된 설정을 가져온다.
    static func load() -> LayoutProfile {
        let data = UserDefaults.standard.data(forKey: udKey) ?? LegacyMacMagic.defaults?.data(forKey: udKey)
        guard let data,
              let profile = try? JSONDecoder().decode(LayoutProfile.self, from: data)
        else { return .defaultProfile }
        return profile
    }

    /// Encodes the profile to JSON and writes it to UserDefaults.
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.udKey)
        }
    }
}

// MARK: - Magic Notch: 저장 형식 호환

extension LayoutProfile {
    private enum CodingKeys: String, CodingKey {
        case placements, triggerSoundPath, clapEnabled, clapThreshold
        case proximityEnabled, registeredDeviceID, registeredDeviceName, gestureEnabled
    }

    /// 새 항목(gestureEnabled 등)이 없는 예전 저장본도 읽을 수 있게 하나하나 기본값을 둔다.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        placements = try c.decodeIfPresent([AppPlacement].self, forKey: .placements) ?? []
        triggerSoundPath = try c.decodeIfPresent(String.self, forKey: .triggerSoundPath)
        clapEnabled = try c.decodeIfPresent(Bool.self, forKey: .clapEnabled) ?? true
        clapThreshold = try c.decodeIfPresent(Float.self, forKey: .clapThreshold) ?? 0.3
        proximityEnabled = try c.decodeIfPresent(Bool.self, forKey: .proximityEnabled) ?? false
        registeredDeviceID = try c.decodeIfPresent(String.self, forKey: .registeredDeviceID)
        registeredDeviceName = try c.decodeIfPresent(String.self, forKey: .registeredDeviceName)
        gestureEnabled = try c.decodeIfPresent(Bool.self, forKey: .gestureEnabled) ?? false
    }
}

/// 따로 쓰던 MacMagic 앱(com.macmagic.macos)의 설정을 한 번 가져온다.
enum LegacyMacMagic {
    static let suiteName = "com.macmagic.macos"

    static var defaults: UserDefaults? { UserDefaults(suiteName: suiteName) }
}
