#if DEBUG
import AppKit

extension StopwatchPlugin {
    /// 스토어 그림용 상태 (포모도로 14:32 남음, 스톱워치 랩 2개)
    @objc func debugRenderSamples(_ folder: NSURL) {
        model.debugSample()
        settings.mode = .pomodoro
        // 크기 점검에서 다른 모드를 그릴 때: MN_DEBUG_MODE=stopwatch|pomodoro|timer
        if let raw = ProcessInfo.processInfo.environment["MN_DEBUG_MODE"], let mode = StopwatchMode(rawValue: raw) {
            settings.mode = mode
        }
    }
}
#endif
