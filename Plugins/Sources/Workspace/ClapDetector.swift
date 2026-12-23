import AVFoundation

/// AVAudioEngine 기반 박수(clap) 감지기
/// Python clap_detector.py 로직을 Swift로 이식
class ClapDetector {

    // MARK: - Configuration (변경 가능)
    var threshold:  Float        = 0.3   // RMS 임계값
    var maxGap:     TimeInterval = 0.8   // 두 박수 사이 최대 허용 간격
    var refractory: TimeInterval = 0.12  // 연속 소음 중복 감지 방지
    var cooldown:   TimeInterval = 2.0   // 트리거 후 재트리거 대기 시간
    /// 배경음 대비 박수 소리의 최소 배율 (음악 오감지 방지)
    var relativeThreshold: Float = 2.0

    // MARK: - Callbacks
    var onDoubleClap: (() -> Void)?

    // MARK: - Private state
    /// Magic Notch: 박수 감지를 처음 켤 때 만든다 (꺼져 있으면 오디오 장치를 전혀 건드리지 않게)
    private var engineStorage: AVAudioEngine?
    private var engine: AVAudioEngine {
        if let engineStorage { return engineStorage }
        let created = AVAudioEngine()
        engineStorage = created
        return created
    }
    private var clapCount      = 0
    private var lastClapTime   = Date.distantPast
    private var lastSoundTime  = Date.distantPast
    private var lastTriggerTime = Date.distantPast
    private let lock = NSLock()
    /// 지속적 배경음 수준 추적 (느린 지수이동평균)
    private var backgroundRMS: Float = 0
    /// 사운드 재생 중 박수 감지 억제 종료 시각
    private var suppressedUntil: Date = .distantPast

    // MARK: - Start / Stop

    /// Magic Notch: 탭이 두 번 걸리면 AVAudioEngine이 예외로 앱을 죽이므로, 항상 기존 탭을 지우고 시작한다.
    /// 마이크 권한이 없거나 입력 장치가 없으면 false.
    @discardableResult
    func start() -> Bool {
        if engine.isRunning { return true }
        let inputNode = engine.inputNode
        inputNode.removeTap(onBus: 0)
        let format    = inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            debugLog("[ClapDetector] 입력 장치 없음")
            return false
        }

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.processBuffer(buffer)
        }

        do {
            try engine.start()
            debugLog("[ClapDetector] 박수 감지 시작 (threshold=\(threshold))")
            return true
        } catch {
            debugLog("[ClapDetector] AVAudioEngine 시작 실패: \(error)")
            inputNode.removeTap(onBus: 0)
            return false
        }
    }

    func stop() {
        guard let engine = engineStorage else { return }
        engine.inputNode.removeTap(onBus: 0)
        if engine.isRunning { engine.stop() }
    }

    func updateThreshold(_ value: Float) {
        threshold = value
    }

    func suppressUntil(_ date: Date) {
        lock.lock(); suppressedUntil = date; lock.unlock()
    }

    // MARK: - Audio processing

    private func processBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else { return }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }

        // RMS 계산
        var sum: Float = 0
        for i in 0..<count { sum += data[i] * data[i] }
        let rms = (sum / Float(count)).squareRoot()

        // 배경음 수준 업데이트 (alpha=0.02 → 약 1~2초 시상수)
        // threshold 체크 전에 업데이트해야 조용한 구간도 반영됨
        backgroundRMS = backgroundRMS * 0.98 + rms * 0.02

        guard rms >= threshold else { return }

        // 배경음 대비 상대 임계값 체크: 음악처럼 지속적으로 큰 소리는 제외
        guard rms >= backgroundRMS * relativeThreshold else { return }

        let now = Date()
        lock.lock()
        defer { lock.unlock() }

        // 쿨다운 / 불응기 / 사운드 재생 중 억제 체크
        guard now.timeIntervalSince(lastTriggerTime) >= cooldown   else { return }
        guard now.timeIntervalSince(lastSoundTime)   >= refractory else { return }
        guard now >= suppressedUntil                               else { return }

        lastSoundTime = now

        // 간격 초과 → 카운트 리셋
        if now.timeIntervalSince(lastClapTime) > maxGap {
            clapCount = 0
        }

        clapCount   += 1
        lastClapTime = now
        debugLog("  [\(clapCount)] 박수 감지 (rms=\(String(format: "%.3f", rms)))")

        if clapCount == 2 {
            let captured = now
            let gap      = maxGap

            DispatchQueue.main.asyncAfter(deadline: .now() + gap) { [weak self] in
                guard let self else { return }
                self.lock.lock()
                defer { self.lock.unlock() }

                // 이미 트리거됐거나 더 늦은 클랩이 발생한 경우 무시
                guard self.lastTriggerTime < captured else { return }

                self.clapCount       = 0
                self.lastClapTime    = .distantPast
                self.lastTriggerTime = Date()

                DispatchQueue.main.async { [weak self] in
                    self?.onDoubleClap?()
                }
            }
        }
    }

    deinit { stop() }
}
