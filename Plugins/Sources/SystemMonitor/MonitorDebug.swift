#if DEBUG
import AppKit

extension SystemMonitorPlugin {
    /// 스토어 그림용 예시 값 (실제로 재지 않는다)
    @objc func debugRenderSamples(_ folder: NSURL) {
        model.debugSample()
        // 노치 화면 그림에서 CPU 칸의 핀(접힌 노치 옆 표시)이 보이도록 (그림 도구의 임시 설정에만 쓴다)
        settings.liveMode = .cpu
    }
}
#endif
