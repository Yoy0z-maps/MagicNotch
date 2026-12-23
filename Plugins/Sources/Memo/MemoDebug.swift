#if DEBUG
import AppKit

extension MemoPlugin {
    /// 스토어 그림용 예시 메모 (파일에 쓰지 않는다. 실제 메모는 읽지 않는다)
    @objc func debugRenderSamples(_ folder: NSURL) {
        store.useSamples([
            ("Call the dentist before Friday", 4),
            ("Wi-Fi password for the guest network: sunflower-42", 38),
            ("Ideas: dark mode for the settings page, faster search", 180),
            ("Pick up oat milk and coffee beans", 1500),
        ])
        panelModel.draft = "Send the slides to Mina and ask whether the demo moves to Thursday"
    }
}
#endif
