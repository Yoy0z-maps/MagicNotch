import AppKit

/// 박수 감지 + 근접 감지 → 앱 활성화 → 창 배치 전체 흐름 조율
class LayoutTriggerManager: ObservableObject {

    private let clapDetector  = ClapDetector()
    /// Magic Notch: 카메라 손 제스처 (mac-magic gesture_watcher.py 이식)
    let gestureDetector = HandGestureDetector()
    /// Magic Notch: 배치가 시작될 때 (노치 피크 표시용). 인자는 무엇으로 시작됐는지.
    var onTriggered: ((String?) -> Void)?   // nil이면 직접 실행(메뉴·테스트 버튼)
    private let windowPlacer  = WindowPlacer()
    private let displayLayout: DisplayLayoutManager
    let proximityMonitor = PhoneProximityMonitor()

    @Published var profile: LayoutProfile = .load() {
        didSet {
            profile.save()
            clapDetector.updateThreshold(profile.clapThreshold)
            proximityMonitor.setRegisteredDevice(
                id:   profile.registeredDeviceID.flatMap { UUID(uuidString: $0) },
                name: profile.registeredDeviceName
            )
            // Magic Notch: 앱 배치 기능이 꺼져 있으면 설정만 저장하고 감지기는 건드리지 않는다
            guard isActive else { return }
            if profile.proximityEnabled {
                if !proximityMonitor.isScanning { proximityMonitor.startScanning() }
            } else if profile.proximityEnabled != oldValue.proximityEnabled {
                proximityMonitor.stopScanning()
            }
            // Magic Notch: 설정에서 박수 감지를 켜고 끄면 바로 반영
            if profile.clapEnabled != oldValue.clapEnabled {
                restart()
            }
            if profile.gestureEnabled != oldValue.gestureEnabled {
                profile.gestureEnabled ? gestureDetector.start() : gestureDetector.stop()
            }
        }
    }

    init(displayLayout: DisplayLayoutManager) {
        self.displayLayout = displayLayout

        clapDetector.threshold = profile.clapThreshold
        clapDetector.onDoubleClap = { [weak self] in
            self?.trigger(source: String(localized: "박수"))
        }
        gestureDetector.onGesture = { [weak self] in
            self?.trigger(source: String(localized: "제스처"))
        }

        proximityMonitor.setRegisteredDevice(
            id:   profile.registeredDeviceID.flatMap { UUID(uuidString: $0) },
            name: profile.registeredDeviceName
        )
        proximityMonitor.onDeviceArrived = { [weak self] in
            DisplayWaker.wake()
            self?.trigger(source: String(localized: "근접"))
        }
    }

    @Published var isListening: Bool = false
    /// Magic Notch: 앱 배치 기능이 켜져 있는지 (설정 → 앱 배치). 꺼져 있으면 마이크·블루투스·카메라를 쓰지 않는다.
    private(set) var isActive = false

    func start() {
        guard !isActive else { return }
        isActive = true
        if profile.clapEnabled {
            isListening = clapDetector.start()
        }
        if profile.proximityEnabled {
            proximityMonitor.startScanning()
        }
        if profile.gestureEnabled {
            gestureDetector.start()
        }
    }

    /// Magic Notch: 모든 감지를 멈춘다
    func stop() {
        guard isActive else { return }
        isActive = false
        clapDetector.stop()
        isListening = false
        proximityMonitor.stopScanning()
        gestureDetector.stop()
    }

    func toggleListening() {
        guard isActive else { return }
        if isListening {
            clapDetector.stop()
            isListening = false
        } else {
            isListening = clapDetector.start()
        }
    }

    func restart() {
        clapDetector.stop()
        if isActive, profile.clapEnabled {
            isListening = clapDetector.start()
        } else {
            isListening = false
        }
    }

    // MARK: - Trigger

    func trigger(source: String? = nil) {
        print("[LayoutTrigger] \(source ?? "manual")! 앱 배치 시작...")
        onTriggered?(source)

        // 트리거 사운드 재생 (재생 중에는 박수 감지 억제)
        if let path = profile.triggerSoundPath,
           FileManager.default.fileExists(atPath: path),
           let sound = NSSound(contentsOfFile: path, byReference: false) {
            let duration = sound.duration
            sound.play()
            clapDetector.suppressUntil(Date().addingTimeInterval(duration + 0.3))
        }

        let placements = profile.placements.filter(\.isEnabled)
        let screens    = displayLayout.screens

        // 1단계: 모든 앱 activate (로딩 시작)
        let bundleNames = placements.map(\.bundleName)
        windowPlacer.activateApps(bundleNames)

        // 2단계: 1.5초 후 창 배치
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.placeAll(placements: placements, screens: screens)
        }

        // 3단계: 0.8초 후 재배치 (macOS 자동 repositioning 방지)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.3) { [weak self] in
            self?.placeAll(placements: placements, screens: screens)
        }
    }

    // MARK: - Private

    private func placeAll(placements: [AppPlacement], screens: [NSScreen]) {
        for p in placements {
            let idx    = p.safeScreenIndex(screenCount: screens.count)
            let screen = screens[idx]
            let rect   = displayLayout.appleScriptRect(screen: screen, region: p.region)
            windowPlacer.place(processName: p.processName,
                               x: rect.x, y: rect.y, w: rect.w, h: rect.h)
        }
    }
}
