#if DEBUG
import AppKit
import KeepAwakeCore

extension KeepAwakePlugin {
    /// 스토어 그림용 상태 (assertion을 걸지 않는다. 실제 설정은 읽기만)
    @objc func debugRenderSamples(_ folder: NSURL) {
        let now = Date()
        let until = now.addingTimeInterval(32 * 60 + 14)
        model.debugSet(reason: .manual(until: until), start: now.addingTimeInterval(-28 * 60), until: until, minutes: 60)
        // 설정 화면 그림용 앱 조건 (그림 도구는 임시 설정 도메인에서 돌아간다)
        settings.triggers = [AppTrigger(bundleID: "com.apple.iWork.Keynote", name: "Keynote", frontmostOnly: true),
                             AppTrigger(bundleID: "com.apple.FaceTime", name: "FaceTime")]
    }
}
#endif
