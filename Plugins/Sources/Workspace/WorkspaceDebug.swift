#if DEBUG
import AppKit

extension WorkspacePlugin {
    /// 스토어 그림용: 이 Mac에 저장된 앱 배치 대신 예시 프로필을 보인다.
    /// 그림 도구는 임시 설정 도메인에서 돌아가므로 실제 설정에는 쓰지 않는다.
    @objc func debugRenderSamples(_ folder: NSURL) {
        var sample = LayoutProfile.defaultProfile
        sample.placements.append(AppPlacement(displayName: "Calendar", bundleName: "Calendar", processName: "Calendar",
                                              screenIndex: 0, region: .rightHalf))
        trigger.profile = sample
    }
}
#endif
