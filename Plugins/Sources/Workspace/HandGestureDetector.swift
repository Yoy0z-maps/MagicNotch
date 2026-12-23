import AVFoundation
import Vision

/// 카메라로 "양손을 모았다가 벌리기" 제스처를 감지한다.
///
/// mac-magic/gesture_watcher.py(MediaPipe)를 Vision `VNDetectHumanHandPoseRequest`로 옮긴 것.
/// 판정 규칙과 수치는 원본과 같다:
/// 양손 손목의 가로 거리(화면 폭 대비)가 0.25 미만으로 8프레임 → "모임",
/// 그 뒤 0.45 초과로 5프레임 → 트리거, 3초 쿨다운.
final class HandGestureDetector: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    // ── 설정 (gesture_watcher.py와 동일) ──
    var closeThreshold: CGFloat = 0.25
    var spreadThreshold: CGFloat = 0.45
    var closeFrames = 8
    var spreadFrames = 5
    var cooldown: TimeInterval = 3.0
    /// 원본은 약 30fps에서 매 프레임 처리. CPU를 아끼려고 2프레임에 1번(약 15fps)만 본다.
    private let frameStride = 2

    /// 메인 스레드에서 불린다
    var onGesture: (() -> Void)?

    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "app.magicnotch.gesture", qos: .userInitiated)
    private let request: VNDetectHumanHandPoseRequest = {
        let request = VNDetectHumanHandPoseRequest()
        request.maximumHandCount = 2
        return request
    }()

    private var configured = false
    private var frameIndex = 0
    private var closeCount = 0
    private var spreadCount = 0
    private var wasClose = false
    private var lastTrigger = Date.distantPast

    private(set) var isRunning = false

    func start() {
        guard !isRunning else { return }
        isRunning = true
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            guard let self else { return }
            guard granted else {
                debugLog("[Gesture] 카메라 권한이 없습니다")
                self.isRunning = false
                return
            }
            self.queue.async {
                guard self.isRunning else { return }
                if !self.configured { self.configure() }
                self.resetState()
                if !self.session.isRunning { self.session.startRunning() }
                debugLog("[Gesture] 카메라 제스처 감지 시작")
            }
        }
    }

    func stop() {
        isRunning = false
        queue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    private func configure() {
        session.beginConfiguration()
        session.sessionPreset = .vga640x480
        if let camera = AVCaptureDevice.default(for: .video),
           let input = try? AVCaptureDeviceInput(device: camera),
           session.canAddInput(input) {
            session.addInput(input)
        }
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }
        session.commitConfiguration()
        configured = true
    }

    private func resetState() {
        closeCount = 0
        spreadCount = 0
        wasClose = false
    }

    // MARK: 프레임 처리

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frameIndex += 1
        guard frameIndex % frameStride == 0 else { return }

        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .up)
        guard (try? handler.perform([request])) != nil else { return }
        let wrists = (request.results ?? []).compactMap { observation -> CGFloat? in
            guard let wrist = try? observation.recognizedPoint(.wrist), wrist.confidence > 0.3 else { return nil }
            return wrist.location.x
        }

        guard wrists.count == 2 else {
            closeCount = 0
            spreadCount = 0
            return
        }
        // 거울상이어도 두 손 사이 거리는 같다
        let distance = abs(wrists[0] - wrists[1])

        if distance < closeThreshold {
            closeCount += 1
            spreadCount = 0
            if closeCount == closeFrames {
                debugLog("[Gesture] 모임 인식 — 이제 양손을 벌리세요")
                wasClose = true
            }
        } else if distance > spreadThreshold {
            spreadCount += 1
            closeCount = 0
            let now = Date()
            if wasClose, spreadCount >= spreadFrames, now.timeIntervalSince(lastTrigger) > cooldown {
                debugLog("[Gesture] 벌림 인식 — 트리거")
                lastTrigger = now
                wasClose = false
                spreadCount = 0
                DispatchQueue.main.async { [weak self] in self?.onGesture?() }
            }
        } else {
            closeCount = 0
            spreadCount = 0
        }
    }
}
