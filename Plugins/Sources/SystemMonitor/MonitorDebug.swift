#if DEBUG
import AppKit

extension SystemMonitorPlugin {
    /// 스토어 그림용 예시 값 (실제로 재지 않는다)
    @objc func debugRenderSamples(_ folder: NSURL) {
        model.debugSample()
    }
}
#endif
