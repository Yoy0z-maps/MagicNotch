import AppKit
import Observation

/// 캡처 설정 (UserDefaults 키는 "capture."으로 시작)
@MainActor
@Observable
final class CaptureSettings {
    enum ImageFormat: String, CaseIterable { case png, jpeg }
    enum RecordingFormat: String, CaseIterable { case mp4, gif }

    var shortcutsEnabled: Bool { didSet { set(shortcutsEnabled, "shortcutsEnabled"); onShortcutsChange?() } }
    /// 캡처한 이미지를 바로 클립보드에 복사
    var autoCopy: Bool { didSet { set(autoCopy, "autoCopy") } }
    /// 캡처한 파일을 저장 폴더에 자동으로 저장
    var autoSave: Bool { didSet { set(autoSave, "autoSave") } }
    var saveFolderPath: String { didSet { set(saveFolderPath, "saveFolder") } }
    /// 화면 구석에 빠른 미리보기 띄우기
    var showQuickAccess: Bool { didSet { set(showQuickAccess, "showQuickAccess") } }
    /// 캡처하자마자 주석 편집기 열기
    var openEditor: Bool { didSet { set(openEditor, "openEditor") } }
    var playSound: Bool { didSet { set(playSound, "playSound") } }
    var imageFormat: ImageFormat { didSet { set(imageFormat.rawValue, "imageFormat") } }
    /// 창 캡처에 그림자와 투명 배경 넣기
    var windowShadow: Bool { didSet { set(windowShadow, "windowShadow") } }

    var recordingFormat: RecordingFormat { didSet { set(recordingFormat.rawValue, "recordingFormat") } }
    var recordingFPS: Int { didSet { set(recordingFPS, "recordingFPS") } }
    var recordMicrophone: Bool { didSet { set(recordMicrophone, "recordMicrophone") } }
    var recordSystemAudio: Bool { didSet { set(recordSystemAudio, "recordSystemAudio") } }
    var recordWebcam: Bool { didSet { set(recordWebcam, "recordWebcam") } }
    var showClicks: Bool { didSet { set(showClicks, "showClicks") } }
    var showKeystrokes: Bool { didSet { set(showKeystrokes, "showKeystrokes") } }
    var showCursor: Bool { didSet { set(showCursor, "showCursor") } }
    var countdown: Bool { didSet { set(countdown, "countdown") } }

    @ObservationIgnored var onShortcutsChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    static var defaultFolder: URL {
        FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Desktop")
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            "capture.shortcutsEnabled": true,
            "capture.autoCopy": true,
            "capture.autoSave": true,
            "capture.saveFolder": Self.defaultFolder.path,
            "capture.showQuickAccess": true,
            "capture.openEditor": false,
            "capture.playSound": true,
            "capture.imageFormat": ImageFormat.png.rawValue,
            "capture.windowShadow": true,
            "capture.recordingFormat": RecordingFormat.mp4.rawValue,
            "capture.recordingFPS": 30,
            "capture.recordMicrophone": false,
            "capture.recordSystemAudio": true,
            "capture.recordWebcam": false,
            "capture.showClicks": true,
            "capture.showKeystrokes": false,
            "capture.showCursor": true,
            "capture.countdown": true,
        ])
        func bool(_ key: String) -> Bool { defaults.bool(forKey: "capture." + key) }
        shortcutsEnabled = bool("shortcutsEnabled")
        autoCopy = bool("autoCopy")
        autoSave = bool("autoSave")
        saveFolderPath = defaults.string(forKey: "capture.saveFolder") ?? Self.defaultFolder.path
        showQuickAccess = bool("showQuickAccess")
        openEditor = bool("openEditor")
        playSound = bool("playSound")
        imageFormat = ImageFormat(rawValue: defaults.string(forKey: "capture.imageFormat") ?? "") ?? .png
        windowShadow = bool("windowShadow")
        recordingFormat = RecordingFormat(rawValue: defaults.string(forKey: "capture.recordingFormat") ?? "") ?? .mp4
        recordingFPS = defaults.integer(forKey: "capture.recordingFPS")
        recordMicrophone = bool("recordMicrophone")
        recordSystemAudio = bool("recordSystemAudio")
        recordWebcam = bool("recordWebcam")
        showClicks = bool("showClicks")
        showKeystrokes = bool("showKeystrokes")
        showCursor = bool("showCursor")
        countdown = bool("countdown")
    }

    var saveFolder: URL { URL(fileURLWithPath: (saveFolderPath as NSString).expandingTildeInPath, isDirectory: true) }

    private func set(_ value: Any, _ key: String) {
        defaults.set(value, forKey: "capture." + key)
    }
}
