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
    // MagicNotch --screenshots <폴더> : README용 스크린샷 (바탕화면 위 노치, 2배 해상도)
    if let index = arguments.firstIndex(of: "--screenshots"), arguments.indices.contains(index + 1) {
        _ = NSApplication.shared
        ScreenshotStudio.run(outputDirectory: URL(filePath: arguments[index + 1]))
        exit(0)
    }
    // MagicNotch --plugin-check <플러그인 폴더> [그림 폴더] : 플러그인을 실제 방식대로 불러와 본다
    if let index = arguments.firstIndex(of: "--plugin-check"), arguments.indices.contains(index + 1) {
        _ = NSApplication.shared
        let output = arguments.indices.contains(index + 2) ? URL(filePath: arguments[index + 2]) : nil
        exit(PluginCheck.run(directory: URL(filePath: arguments[index + 1]), output: output))
    }
    // MagicNotch --store-art <플러그인 폴더> <출력 폴더> : 플러그인 스토어 그림
    if let index = arguments.firstIndex(of: "--store-art"), arguments.indices.contains(index + 2) {
        _ = NSApplication.shared
        exit(StoreArt.run(plugins: URL(filePath: arguments[index + 1]), output: URL(filePath: arguments[index + 2])))
    }
    // MagicNotch --store-check <catalog.json 주소> <그림 폴더> : 플러그인 스토어 창을 그려 본다
    if let index = arguments.firstIndex(of: "--store-check"), arguments.indices.contains(index + 2),
       let url = URL(string: arguments[index + 1]) {
        _ = NSApplication.shared
        let output = URL(filePath: arguments[index + 2])
        Task { exit(await PluginCheck.runStore(catalog: url, output: output)) }
        RunLoop.main.run()
    }
    // MagicNotch --clipboard-check : 스크린샷 가져오기·캡처 이미지 기록 확인 (임시 폴더·임시 기록만 쓴다)
    if arguments.contains("--clipboard-check") {
        _ = NSApplication.shared
        Task { exit(await ClipboardService.runScreenshotCheck()) }
        RunLoop.main.run()
    }
    // MagicNotch --shortcut-check : 단축키 저장·검사·macOS 단축키 이름 확인 (임시 설정만 쓴다)
    if arguments.contains("--shortcut-check") {
        _ = NSApplication.shared
        exit(MainActor.assumeIsolated { ShortcutCheck.run() })
    }
    // MagicNotch --media-check : 지금 재생 중 표지 처리 확인 (도우미·재생 앱은 건드리지 않음)
    if arguments.contains("--media-check") {
        _ = NSApplication.shared
        exit(NowPlayingService.runSelfCheck())
    }
    // MagicNotch --plugin-install-check <catalog.json 주소> : 앱의 플러그인 설치 과정을 임시 폴더에서 해 본다
    if let index = arguments.firstIndex(of: "--plugin-install-check"), arguments.indices.contains(index + 1),
       let url = URL(string: arguments[index + 1]) {
        _ = NSApplication.shared
        Task { exit(await PluginCheck.runInstall(catalog: url)) }
        RunLoop.main.run()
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
