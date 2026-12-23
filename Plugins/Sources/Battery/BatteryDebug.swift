#if DEBUG
import AppKit

extension BatteryPlugin {
    /// 스토어 그림용 예시 값 (실제 배터리를 읽지 않는다)
    @objc func debugRenderSamples(_ folder: NSURL) {
        model.debugSample()
    }
}
#endif
