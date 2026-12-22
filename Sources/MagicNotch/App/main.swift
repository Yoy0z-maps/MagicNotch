import AppKit

MainActor.assumeIsolated {
    #if DEBUG
    // MagicNotch --snapshot <폴더> : UI를 PNG로 그려 보고 종료
    let arguments = CommandLine.arguments
    if let index = arguments.firstIndex(of: "--snapshot"), arguments.indices.contains(index + 1) {
        _ = NSApplication.shared
        Snapshotter.run(outputDirectory: URL(filePath: arguments[index + 1]))
        exit(0)
    }
    #endif

    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    // delegate는 약한 참조라 실행 내내 붙잡아 둔다
    withExtendedLifetime(delegate) {
        app.run()
    }
}
