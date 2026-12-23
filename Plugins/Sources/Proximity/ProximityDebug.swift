#if DEBUG
import AppKit

extension ProximityPlugin {
    /// 스토어 그림용 상태: 예시 iPhone을 등록하고 '근처에 있음'으로 보인다.
    /// 그림 도구는 임시 설정 도메인에서 돌아가고, 블루투스는 켜지 않는다 (start()를 부르지 않음).
    @objc func debugRenderSamples(_ folder: NSURL) {
        settings.deviceID = "6F1C2A4E-8B3D-4C59-9E21-7A0D5B3C1F88"
        settings.deviceName = "iPhone"
        monitor.debugSetSample(nearby: true, lastSeen: Date().addingTimeInterval(-40))
    }
}
#endif
