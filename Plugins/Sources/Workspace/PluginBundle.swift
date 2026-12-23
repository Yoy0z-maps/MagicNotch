import Foundation

/// 이 플러그인 번들 (번역은 번들 안의 Localizable.strings에서 찾는다)
final class PluginBundleToken: NSObject {}

extension Bundle {
    static let plugin = Bundle(for: PluginBundleToken.self)
}

/// 플러그인 번들의 번역 문구. SwiftUI의 `Text("…")`는 앱 번들에서 찾으므로 플러그인 화면은 이걸 쓴다.
func L(_ key: String.LocalizationValue) -> String {
    String(localized: key, bundle: .plugin)
}

/// 개발 빌드에서만 콘솔에 남긴다 (배포 빌드는 아무것도 찍지 않는다)
func debugLog(_ message: @autoclosure () -> String) {
    #if DEBUG
    print(message())
    #endif
}
