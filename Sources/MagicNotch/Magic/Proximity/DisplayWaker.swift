import Foundation

/// Wakes a sleeping display using `caffeinate -u -t 1`.
///
/// `caffeinate -u` creates a user-activity power assertion which macOS
/// treats as real user presence — the only reliable way to wake a sleeping
/// display from a sandboxed user-space process without accessibility permissions.
struct DisplayWaker {

    static func wake() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        task.arguments = ["-u", "-t", "1"]
        try? task.run()
    }
}
