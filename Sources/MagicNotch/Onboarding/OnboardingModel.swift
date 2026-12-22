import AppKit
import MagicNotchKit
import Observation

/// 첫 실행 안내. 단계마다 실제 기능을 직접 해 보면 완료 표시가 켜지고, 언제든 건너뛸 수 있다.
@MainActor
@Observable
final class OnboardingModel {
    enum Step: Int, CaseIterable, Identifiable {
        case welcome, notch, clipboard, tray, permission, plugins, done
        var id: Int { rawValue }

        /// 직접 해 보는 단계 (진행 점으로 보인다)
        static let tasks: [Step] = [.notch, .clipboard, .tray, .permission, .plugins]
    }

    var step: Step = .welcome
    private(set) var completed: Set<Step> = []
    /// 클립보드 단계: 문장을 복사했는지
    private(set) var copied = false
    private(set) var trusted = AXIsProcessTrusted()
    /// 플러그인이 알려 온 일 ("직접 해 보기" 확인용)
    private(set) var pluginEvents: Set<String> = []

    let services: AppServices
    @ObservationIgnored var onFinish: () -> Void = {}
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var permissionTimer: Timer?

    init(services: AppServices) {
        self.services = services
        if trusted { completed.insert(.permission) }
        let center = NotificationCenter.default
        func observe(_ name: Notification.Name, _ handler: @escaping @MainActor (Notification) -> Void) {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { note in
                MainActor.assumeIsolated { handler(note) }
            })
        }
        observe(.magicNotchDidShowTab) { [weak self] note in
            self?.complete(.notch)
            if (note.userInfo?["tab"] as? String) == NotchTab.clipboard.rawValue { self?.complete(.clipboard) }
        }
        observe(.magicNotchDidCaptureClipboard) { [weak self] _ in self?.copied = true }
        observe(.magicNotchDidDropToTray) { [weak self] _ in self?.complete(.tray) }
        observe(PluginEvent.notification) { [weak self] note in
            if let name = note.userInfo?[PluginEvent.nameKey] as? String { self?.pluginEvents.insert(name) }
        }

        // 권한은 시스템 설정에서 바뀌므로 열려 있는 동안 1초마다 확인한다
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let trusted = AXIsProcessTrusted()
                if trusted != self.trusted { self.trusted = trusted }
                if trusted { self.complete(.permission) }
            }
        }
    }

    func stop() {
        permissionTimer?.invalidate()
        permissionTimer = nil
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
    }

    func complete(_ step: Step) {
        guard !completed.contains(step) else { return }
        completed.insert(step)
    }

    func isCompleted(_ step: Step) -> Bool {
        // 플러그인 단계는 하나라도 설치하면 완료
        step == .plugins ? !services.plugins.installed.isEmpty : completed.contains(step)
    }

    func next() {
        guard let next = Step(rawValue: step.rawValue + 1) else {
            onFinish()
            return
        }
        step = next
    }

    func back() {
        if let previous = Step(rawValue: step.rawValue - 1) { step = previous }
    }

    func finish() { onFinish() }

    // MARK: 단계별 동작

    /// 클립보드 단계의 예시 문장
    static var sampleSentence: String { String(localized: "Magic Notch는 복사한 것을 기억해요 ✨") }

    func copySample() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(Self.sampleSentence, forType: .string)
    }

    func requestPermission() {
        PasteSimulator.requestTrust()
        PasteSimulator.openAccessibilitySettings()
    }

    /// 파일 트레이 단계에서 끌어 볼 예시 파일 (임시 폴더)
    @ObservationIgnored lazy var sampleFile: URL? = {
        let folder = FileManager.default.temporaryDirectory.appending(path: "MagicNotchOnboarding", directoryHint: .isDirectory)
        let url = folder.appending(path: String(localized: "Magic Notch 예시") + ".txt")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try String(localized: "노치로 끌어다 놓은 파일은 트레이에 보관됩니다. 원본은 그대로 있습니다.")
                .write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }()
}
