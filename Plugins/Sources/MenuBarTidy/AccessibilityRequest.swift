import AppKit
import ApplicationServices

/// 손쉬운 사용 권한을 달라고 할 때.
/// macOS는 요청 창을 앱마다 처음 한 번만 띄우고, 그 뒤로는 아무 일도 하지 않는다.
/// Magic Notch 1.2.0까지는 앱도 노치 알림만 띄워서, 사용자가 어디서 허용해야 하는지 알 수 없었다.
/// 그래서 요청 창이 뜨지 않으면 이 플러그인이 직접 시스템 설정의 손쉬운 사용을 연다 (앱 버전과 상관없이).
@MainActor
enum AccessibilityRequest {
    private static var lastRequest: Date?

    static func request() {
        guard !AXIsProcessTrusted() else { return }
        // 연달아 눌러도 시스템 설정을 여러 번 열지 않는다 (앱 1.3.0도 같은 일을 하므로 겹쳐도 한 번만 열린 것처럼 보인다)
        if let last = lastRequest, Date().timeIntervalSince(last) < 2 { return }
        lastRequest = Date()
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            if !AXIsProcessTrusted(), !isPromptVisible { openSettings() }
        }
    }

    static func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// macOS의 손쉬운 사용 요청 창이 화면에 떠 있는지 (창 주인 이름만 본다. 화면 기록 권한이 필요 없다)
    private static var isPromptVisible: Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { ($0[kCGWindowOwnerName as String] as? String)?.localizedCaseInsensitiveContains("universalAccessAuthWarn") == true }
    }
}
