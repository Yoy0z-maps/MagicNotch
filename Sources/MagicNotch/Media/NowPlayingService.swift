import AppKit
import Observation

/// 재생 정보와 제어.
///
/// 기본: 시스템 '지금 재생 중'을 도우미(NowPlayingBridge)로 읽는다. Music·Spotify뿐 아니라
/// 브라우저(YouTube 등)도 나오고, 앨범 아트·재생 위치·제어까지 권한 없이 된다.
///
/// 도우미를 쓸 수 없으면(perl이 없는 macOS 등) 예전 방식으로 돌아간다:
/// - 곡 정보·재생 상태: Music·Spotify가 보내는 분산 알림 (권한 필요 없음)
/// - 앨범 아트·재생 위치·제어: AppleScript (처음 한 번 "자동화" 권한을 묻는다)
@MainActor
@Observable
final class NowPlayingService {
    enum Player: String, CaseIterable {
        case music = "com.apple.Music"
        case spotify = "com.spotify.client"

        /// AppleScript에서 부르는 이름. 시스템 언어와 상관없이 고정이다.
        var appName: String {
            switch self {
            case .music: "Music"
            case .spotify: "Spotify"
            }
        }

        /// 화면에 보이는 이름. 시스템 언어에 맞춘 앱 이름("ミュージック", "音乐" 등)
        var displayName: String {
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: rawValue) else { return appName }
            return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        }

        var notificationName: Notification.Name {
            switch self {
            case .music: Notification.Name("com.apple.Music.playerInfo")
            case .spotify: Notification.Name("com.spotify.client.PlaybackStateChanged")
            }
        }

        var isRunning: Bool {
            !NSRunningApplication.runningApplications(withBundleIdentifier: rawValue).isEmpty
        }

        var isInstalled: Bool {
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: rawValue) != nil
        }

        func open() {
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: rawValue) else { return }
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    struct Track: Equatable {
        var id: String
        var title: String
        var artist: String
        var album: String
        var duration: Double?
        /// 재생 중인 앱 (Music, Spotify, 브라우저 등)
        var sourceBundleID: String

        init(id: String, title: String, artist: String, album: String, duration: Double?, sourceBundleID: String) {
            self.id = id
            self.title = title
            self.artist = artist
            self.album = album
            self.duration = duration
            self.sourceBundleID = sourceBundleID
        }

        init(id: String, title: String, artist: String, album: String, duration: Double?, player: Player) {
            self.init(id: id, title: title, artist: artist, album: album, duration: duration, sourceBundleID: player.rawValue)
        }

        /// Music·Spotify면 그 앱 (예전 방식의 AppleScript 제어용)
        var player: Player? { Player(rawValue: sourceBundleID) }

        /// 화면에 보이는 앱 이름 (시스템 언어에 맞춘 이름)
        @MainActor var sourceName: String { NowPlayingService.appName(for: sourceBundleID) }
    }

    private(set) var track: Track?
    private(set) var isPlaying = false
    private(set) var artwork: NSImage?
    private(set) var position: Double = 0
    private(set) var positionUpdatedAt = Date()
    /// 재생 속도 (YouTube 1.5배속 등). 재생 위치 계산에 쓴다
    private(set) var playbackRate: Double = 1
    /// 자동화 권한이 거부되어 아트·제어를 못 쓰는 상태
    private(set) var needsAutomationPermission = false

    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var artworkTrackID: String?
    /// 앨범 아트를 받지 못한 횟수 (곡마다). 몇 번까지만 다시 시도한다.
    @ObservationIgnored private var artworkFailures: [String: Int] = [:]
    @ObservationIgnored private var enabled = true
    @ObservationIgnored private var started = false

    /// 시스템 '지금 재생 중' 도우미를 쓰는 중인지. 아니면 Music·Spotify만 예전 방식으로 읽는다.
    @ObservationIgnored private var usingBridge = false
    @ObservationIgnored private var bridge: NowPlayingBridge?
    /// 도우미가 예기치 않게 끝난 시각들. 짧은 시간에 여러 번 끝나면 예전 방식으로 돌아간다.
    @ObservationIgnored private var bridgeExits: [Date] = []
    /// 도우미에 표지를 다시 보내 달라고 한 표지 (같은 표지는 한 번만 묻는다)
    @ObservationIgnored private var requestedArtworkID: String?

    func start() {
        started = true
        if NowPlayingBridge.isSupported {
            usingBridge = true
            if enabled { startBridge() }
        }
        let center = DistributedNotificationCenter.default()
        for player in Player.allCases {
            observers.append(center.addObserver(forName: player.notificationName, object: nil, queue: .main) { [weak self] note in
                let info = note.userInfo ?? [:]
                MainActor.assumeIsolated { self?.handleNotification(info, from: player) }
            })
        }
        // 이미 재생 중인 앱이 있으면 한 번 읽어 둔다 (꺼져 있는 앱은 깨우지 않음)
        refreshLegacyPlayers()
    }

    func setEnabled(_ value: Bool) {
        let changed = enabled != value
        enabled = value
        if !value {
            bridge?.stop()
            clear()
        } else if changed, started {
            if usingBridge { startBridge() } else { refreshLegacyPlayers() }
        }
    }

    private func refreshLegacyPlayers() {
        guard !usingBridge else { return }
        for player in Player.allCases where player.isRunning {
            refresh(player)
        }
    }

    /// 화면에 보이는 앱 이름. 시스템 언어에 맞춘 이름("ミュージック" 등)을 한 번 찾아 기억한다.
    static func appName(for bundleID: String) -> String {
        if let cached = appNames[bundleID] { return cached }
        var name = Player(rawValue: bundleID)?.appName ?? bundleID
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        }
        appNames[bundleID] = name
        return name
    }

    private static var appNames: [String: String] = [:]

    /// 지금 재생 위치 (초)
    func currentPosition(at date: Date = Date()) -> Double {
        var value = position
        if isPlaying { value += date.timeIntervalSince(positionUpdatedAt) * max(playbackRate, 0) }
        if let duration = track?.duration { value = min(value, duration) }
        return max(0, value)
    }

    // MARK: 알림

    private func handleNotification(_ info: [AnyHashable: Any], from player: Player) {
        guard enabled, !usingBridge else { return }
        let state = (info["Player State"] as? String ?? "").lowercased()

        if state == "stopped" {
            if track?.player == player { clear() }
            return
        }
        // 다른 앱이 재생 중일 때 이 앱의 '일시정지' 알림은 무시
        if state != "playing", let current = track, current.player != player, isPlaying { return }

        let title = info["Name"] as? String ?? ""
        let artist = info["Artist"] as? String ?? ""
        let album = info["Album"] as? String ?? ""
        let durationMS = (info["Total Time"] as? Double) ?? (info["Duration"] as? Double)
        let id = (info["Track ID"] as? String)
            ?? (info["PersistentID"]).map { "\($0)" }
            ?? "\(player.rawValue)|\(title)|\(artist)"

        guard !title.isEmpty else {
            // 곡 정보가 빠진 알림 (상태만 바뀜)
            refresh(player)
            return
        }
        let newTrack = Track(id: id, title: title, artist: artist, album: album,
                             duration: durationMS.map { $0 / 1000 }, player: player)
        let trackChanged = newTrack.id != track?.id
        track = newTrack
        isPlaying = state == "playing"
        playbackRate = 1
        if let seconds = info["Playback Position"] as? Double {
            position = seconds
            positionUpdatedAt = Date()
        } else if trackChanged {
            position = 0
            positionUpdatedAt = Date()
        }
        if trackChanged { artwork = nil }
        refresh(player, includeArtwork: trackChanged || artwork == nil)
    }

    private func clear() {
        track = nil
        isPlaying = false
        artwork = nil
        artworkTrackID = nil
        position = 0
        playbackRate = 1
    }

    // MARK: 시스템 '지금 재생 중' 도우미

    private func startBridge() {
        if bridge == nil {
            bridge = NowPlayingBridge { [weak self] event in self?.handleBridge(event) }
        }
        bridge?.start()
    }

    private func handleBridge(_ event: NowPlayingBridge.Event) {
        guard usingBridge else { return }
        switch event {
        case .ready:
            needsAutomationPermission = false
        case .empty:
            if enabled { clear() }
        case .update(let update):
            if enabled { apply(update) }
        case .unavailable:
            fallBackToLegacy()
        case .exited:
            guard enabled, started else { return }
            let now = Date()
            bridgeExits = bridgeExits.filter { now.timeIntervalSince($0) < 60 } + [now]
            if bridgeExits.count >= 3 {
                fallBackToLegacy()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                    guard let self, self.usingBridge, self.enabled else { return }
                    self.startBridge()
                }
            }
        }
    }

    /// 도우미를 쓸 수 없을 때: Music·Spotify만 예전 방식으로 읽는다
    private func fallBackToLegacy() {
        NSLog("Magic Notch: system now playing is unavailable; falling back to Music and Spotify only")
        usingBridge = false
        bridge?.stop()
        bridge = nil
        clear()
        refreshLegacyPlayers()
    }

    private func apply(_ update: NowPlayingBridge.Update) {
        let id = "\(update.bundleID)|\(update.title)|\(update.artist)|\(update.album)"
        let trackChanged = id != track?.id
        track = Track(id: id, title: update.title, artist: update.artist, album: update.album,
                      duration: update.duration.flatMap { $0 > 0 ? $0 : nil }, sourceBundleID: update.bundleID)
        isPlaying = update.isPlaying
        playbackRate = update.rate > 0 ? update.rate : 1
        position = update.elapsed ?? (trackChanged ? 0 : currentPosition())
        positionUpdatedAt = update.elapsed == nil ? Date() : update.timestamp
        if let image = update.artwork {
            artwork = NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
            artworkTrackID = update.artworkID
        } else if trackChanged {
            // 새 곡인데 표지가 아직 오지 않았다. 앱 아이콘을 보이다가 표지가 오면 바꾼다.
            artwork = nil
            artworkTrackID = nil
            if !update.artworkID.isEmpty { requestArtwork(update.artworkID) }
        } else if !update.artworkID.isEmpty, update.artworkID != artworkTrackID {
            // 도우미는 보냈다고 여기는 표지를 앱이 갖고 있지 않다 (읽기 실패 등). 한 번 다시 받는다.
            requestArtwork(update.artworkID)
        }
        // 같은 곡인데 이번 정보에 표지가 빠진 경우(artworkID가 비어 있음)는 지금 표지를 그대로 둔다.
        // Spotify는 곡이 바뀐 직후 표지 없이 정보를 한 번 더 보내는데, 이때 지우면 앱 로고로 돌아가 버린다.
    }

    private func requestArtwork(_ artworkID: String) {
        guard requestedArtworkID != artworkID else { return }
        requestedArtworkID = artworkID
        bridge?.send("artwork")
    }

    // MARK: AppleScript 조회

    /// 상태·위치(+ 필요하면 아트)를 다시 읽는다
    func refresh(_ player: Player, includeArtwork: Bool = true) {
        guard enabled, player.isRunning else { return }
        Task {
            let result = await AppleScriptRunner.run(Self.infoScript(for: player))
            switch result {
            case .failure(let error):
                if error.isNotAuthorized { needsAutomationPermission = true }
                // Spotify에 물어보지 못해도(자동화 권한 없음 등) 알림에 온 곡 ID로 표지를 받을 수 있다
                if includeArtwork, player == .spotify, track?.player == .spotify {
                    await loadArtwork(nil, from: player)
                }
            case .success(let list):
                needsAutomationPermission = false
                apply(list, from: player)
                if includeArtwork { await loadArtwork(list, from: player) }
            }
        }
    }

    private func apply(_ list: NSAppleEventDescriptor, from player: Player) {
        let state = list.item(1)?.stringValue?.lowercased() ?? "stopped"
        guard state != "stopped", state != "notrunning", let title = list.item(2)?.stringValue else {
            if track?.player == player { clear() }
            return
        }
        let artist = list.item(3)?.stringValue ?? ""
        let album = list.item(4)?.stringValue ?? ""
        let duration = list.item(5)?.doubleValue
        let id = list.item(8)?.stringValue ?? track.flatMap { $0.title == title && $0.player == player ? $0.id : nil }
            ?? "\(player.rawValue)|\(title)|\(artist)"
        if id != track?.id { artwork = nil }
        track = Track(id: id, title: title, artist: artist, album: album,
                      duration: duration.flatMap { $0 > 0 ? $0 : nil }, player: player)
        isPlaying = state == "playing"
        position = list.item(6)?.doubleValue ?? 0
        positionUpdatedAt = Date()
    }

    /// list는 AppleScript로 읽은 곡 정보. 읽지 못했으면 nil (Spotify는 곡 ID만으로도 표지를 찾는다)
    private func loadArtwork(_ list: NSAppleEventDescriptor?, from player: Player) async {
        guard let trackID = track?.id, artworkTrackID != trackID else { return }
        artworkTrackID = trackID
        var image: NSImage?
        switch player {
        case .spotify:
            image = await Self.spotifyArtwork(urlString: list?.item(7)?.stringValue, trackID: trackID)
        case .music:
            guard list != nil else { return }
            if case .success(let descriptor) = await AppleScriptRunner.run(
                #"tell application "Music" to return raw data of artwork 1 of current track"#) {
                image = NSImage(data: descriptor.data)
            }
        }
        guard track?.id == trackID else { return }
        artwork = image
        if image == nil {
            // 네트워크가 잠깐 안 될 수 있으니 다음 갱신 때 두 번까지 다시 시도한다
            let failures = (artworkFailures[trackID] ?? 0) + 1
            artworkFailures = [trackID: failures]
            if failures < 3 { artworkTrackID = nil }
        }
    }

    /// Spotify 앨범 아트.
    /// AppleScript의 artwork url은 http 주소일 때가 있는데, 앱은 https만 허용(ATS)하므로 https로 바꿔 받는다.
    /// 그래도 안 되면 Spotify 공개 oEmbed(로그인 불필요)로 표지 주소를 찾는다.
    nonisolated static func spotifyArtwork(urlString: String?, trackID: String) async -> NSImage? {
        if let urlString, var components = URLComponents(string: urlString), components.host != nil {
            if components.scheme == "http" { components.scheme = "https" }
            if let url = components.url, let image = await image(at: url) { return image }
        }
        // spotify:track:ID → https://open.spotify.com/track/ID (광고 등 다른 종류는 표지가 없다)
        let parts = trackID.split(separator: ":")
        guard parts.count == 3, parts[0] == "spotify", ["track", "episode"].contains(parts[1]),
              var oembed = URLComponents(string: "https://open.spotify.com/oembed") else { return nil }
        oembed.queryItems = [URLQueryItem(name: "url", value: "https://open.spotify.com/\(parts[1])/\(parts[2])")]
        guard let url = oembed.url,
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let thumbnail = (json["thumbnail_url"] as? String).flatMap(URL.init(string:)) else { return nil }
        return await image(at: thumbnail)
    }

    private nonisolated static func image(at url: URL) async -> NSImage? {
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) ?? true,
              let image = NSImage(data: data), image.isValid else { return nil }
        return image
    }

    // MARK: 제어

    func togglePlayPause() {
        control("playpause", bridgeCommand: "toggle", optimistic: { $0.isPlaying.toggle() })
    }
    func nextTrack() { control("next track", bridgeCommand: "next") }
    func previousTrack() { control("previous track", bridgeCommand: "previous") }

    func seek(to seconds: Double) {
        position = seconds
        positionUpdatedAt = Date()
        control("set player position to \(seconds)", bridgeCommand: "seek \(seconds)")
    }

    private func control(_ command: String, bridgeCommand: String, optimistic: ((NowPlayingService) -> Void)? = nil) {
        if usingBridge, let bridge, bridge.isRunning {
            if let optimistic {
                position = currentPosition()
                positionUpdatedAt = Date()
                optimistic(self)
            }
            bridge.send(bridgeCommand)
            return
        }
        guard let player = track?.player ?? Player.allCases.first(where: \.isRunning) else { return }
        if let optimistic {
            position = currentPosition()
            positionUpdatedAt = Date()
            optimistic(self)
        }
        Task {
            let result = await AppleScriptRunner.run("tell application \"\(player.appName)\" to \(command)")
            if case .failure(let error) = result, error.isNotAuthorized {
                needsAutomationPermission = true
            }
            refresh(player, includeArtwork: false)
        }
    }

    static func openAutomationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: 스크립트

    private static func infoScript(for player: Player) -> String {
        let name = player.appName
        // Spotify의 duration은 밀리초, Music은 초
        let duration = player == .spotify ? "(duration of t) / 1000" : "duration of t"
        let extra = player == .spotify ? ", artwork url of t, id of t" : ""
        return """
        if application "\(name)" is running then
            tell application "\(name)"
                with timeout of 3 seconds
                    set st to player state as string
                    if st is "stopped" then return {st}
                    set t to current track
                    return {st, name of t, artist of t, album of t, \(duration), player position\(extra)}
                end timeout
            end tell
        end if
        return {"notrunning"}
        """
    }

    #if DEBUG
    func setSample(_ track: Track?, artwork: NSImage?, playing: Bool, position: Double) {
        self.track = track
        self.artwork = artwork
        self.isPlaying = playing
        self.position = position
        self.positionUpdatedAt = Date()
    }
    #endif
}

#if DEBUG
extension NowPlayingService {
    /// MagicNotch --media-check : 도우미가 보내는 정보 순서를 흉내 내서 표지 처리를 확인한다.
    /// 실제 도우미나 재생 중인 앱은 건드리지 않는다.
    static func runSelfCheck() -> Int32 {
        let service = NowPlayingService()
        var failures = 0
        func image() -> CGImage? {
            let context = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0,
                                    space: CGColorSpaceCreateDeviceRGB(),
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            return context?.makeImage()
        }
        func send(_ title: String, artworkID: String, withImage: Bool) {
            service.apply(NowPlayingBridge.Update(
                bundleID: "com.spotify.client", title: title, artist: "Artist", album: "Album",
                duration: 200, elapsed: 1, rate: 1, timestamp: Date(), isPlaying: true,
                artworkID: artworkID, artwork: withImage ? image() : nil))
        }
        func expect(_ condition: Bool, _ label: String) {
            print(condition ? "✓" : "✗", label)
            if !condition { failures += 1 }
        }

        send("A", artworkID: "A|1", withImage: true)
        expect(service.artwork != nil, "곡 A: 표지가 보인다")
        send("A", artworkID: "", withImage: false)
        expect(service.artwork != nil, "곡 A: 표지가 빠진 정보가 와도 표지를 지우지 않는다")
        send("A", artworkID: "A|1", withImage: false)
        expect(service.artwork != nil && service.requestedArtworkID == nil, "곡 A: 같은 표지 ID면 그대로, 다시 받지 않는다")
        send("B", artworkID: "", withImage: false)
        expect(service.artwork == nil, "곡 B: 표지가 오기 전에는 앱 아이콘")
        send("B", artworkID: "B|1", withImage: true)
        expect(service.artwork != nil, "곡 B: 표지가 오면 바로 보인다")
        send("B", artworkID: "", withImage: false)
        expect(service.artwork != nil, "곡 B: 다시 표지가 빠진 정보가 와도 유지")
        send("B", artworkID: "B|2", withImage: false)
        expect(service.artwork != nil && service.requestedArtworkID == "B|2", "곡 B: 못 받은 표지는 도우미에 다시 요청")
        send("C", artworkID: "C|1", withImage: false)
        expect(service.artwork == nil && service.requestedArtworkID == "C|1", "곡 C: 새 곡 표지를 못 받았으면 다시 요청")
        print(failures == 0 ? "모두 통과" : "실패 \(failures)개")
        return failures == 0 ? 0 : 1
    }
}
#endif
