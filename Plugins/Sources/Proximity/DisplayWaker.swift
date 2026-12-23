import CoreGraphics
import Foundation

/// 잠든 화면을 깨운다 (`caffeinate -u`: macOS가 사용자가 있다고 보는 표시. 권한이 필요 없다)
enum DisplayWaker {
    static func wake() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        task.arguments = ["-u", "-t", "1"]
        try? task.run()
    }

    /// 화면이 잠겨 있는지 (잠긴 동안에는 앱을 열거나 창을 옮길 수 없다)
    static var isScreenLocked: Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return session["CGSSessionScreenIsLocked"] as? Bool ?? false
    }
}
