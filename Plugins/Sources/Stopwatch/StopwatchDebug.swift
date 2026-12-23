#if DEBUG
import AppKit

extension StopwatchPlugin {
    /// 스토어 그림용 상태 (포모도로 14:32 남음, 스톱워치 랩 2개)
    @objc func debugRenderSamples(_ folder: NSURL) {
        model.debugSample()
        settings.mode = .pomodoro
    }
}
#endif
