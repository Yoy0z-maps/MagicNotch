import AppKit

/// AppleScript를 메인 스레드 밖의 한 줄 큐에서 실행한다.
/// (앱을 켜거나 창을 옮기는 스크립트는 몇 초씩 걸릴 수 있어 노치 UI를 멈추지 않게)
enum AppleScriptRunner {
    struct ScriptError: Error, CustomStringConvertible {
        let number: Int
        let message: String
        var description: String { "AppleScript \(number): \(message)" }
        /// 자동화 권한이 거부됨
        var isNotAuthorized: Bool { number == -1743 }
    }

    private static let queue = DispatchQueue(label: "app.magicnotch.applescript", qos: .userInitiated)

    static func run(_ source: String) async -> Result<NSAppleEventDescriptor, ScriptError> {
        await withCheckedContinuation { continuation in
            queue.async {
                continuation.resume(returning: runSync(source))
            }
        }
    }

    /// 결과가 필요 없을 때
    static func fire(_ source: String, label: String = "AppleScript") {
        queue.async {
            if case .failure(let error) = runSync(source) {
                NSLog("Magic Notch: \(label) 오류 — \(error)")
            }
        }
    }

    private static func runSync(_ source: String) -> Result<NSAppleEventDescriptor, ScriptError> {
        guard let script = NSAppleScript(source: source) else {
            return .failure(ScriptError(number: -1, message: String(localized: "스크립트를 만들 수 없음")))
        }
        var errorInfo: NSDictionary?
        let result = script.executeAndReturnError(&errorInfo)
        if let errorInfo {
            return .failure(ScriptError(
                number: errorInfo[NSAppleScript.errorNumber] as? Int ?? -1,
                message: errorInfo[NSAppleScript.errorMessage] as? String ?? "\(errorInfo)"
            ))
        }
        return .success(result)
    }
}

extension NSAppleEventDescriptor {
    /// 1부터 시작하는 목록 항목
    func item(_ index: Int) -> NSAppleEventDescriptor? {
        guard index >= 1, index <= numberOfItems else { return nil }
        return atIndex(index)
    }
}
