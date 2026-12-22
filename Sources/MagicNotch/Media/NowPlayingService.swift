import AppKit
import Observation

/// Music·Spotify 재생 정보와 제어.
///
/// - 곡 정보·재생 상태: 두 앱이 보내는 분산 알림을 듣는다 (권한 필요 없음).
/// - 앨범 아트·재생 위치·제어: AppleScript (처음 한 번 "자동화" 권한을 묻는다).
///
/// macOS 15.4부터 서드파티 앱은 MediaRemote(시스템 '지금 재생 중')를 읽을 수 없어
/// 브라우저 등 다른 플레이어는 아직 지원하지 않는다.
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
        var player: Player
    }

    private(set) var track: Track?
    private(set) var isPlaying = false
    private(set) var artwork: NSImage?
    private(set) var position: Double = 0
    private(set) var positionUpdatedAt = Date()
    /// 자동화 권한이 거부되어 아트·제어를 못 쓰는 상태
    private(set) var needsAutomationPermission = false

    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var artworkTrackID: String?
    /// 앨범 아트를 받지 못한 횟수 (곡마다). 몇 번까지만 다시 시도한다.
    @ObservationIgnored private var artworkFailures: [String: Int] = [:]
    @ObservationIgnored private var enabled = true

    func start() {
        let center = DistributedNotificationCenter.default()
        for player in Player.allCases {
            observers.append(center.addObserver(forName: player.notificationName, object: nil, queue: .main) { [weak self] note in
                let info = note.userInfo ?? [:]
                MainActor.assumeIsolated { self?.handleNotification(info, from: player) }
            })
        }
        // 이미 재생 중인 앱이 있으면 한 번 읽어 둔다 (꺼져 있는 앱은 깨우지 않음)
        for player in Player.allCases where player.isRunning {
            refresh(player)
        }
    }

    func setEnabled(_ value: Bool) {
        enabled = value
        if !value { clear() }
    }

    /// 지금 재생 위치 (초)
    func currentPosition(at date: Date = Date()) -> Double {
        var value = position
        if isPlaying { value += date.timeIntervalSince(positionUpdatedAt) }
        if let duration = track?.duration { value = min(value, duration) }
        return max(0, value)
    }

    // MARK: 알림

    private func handleNotification(_ info: [AnyHashable: Any], from player: Player) {
        guard enabled else { return }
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

    private func loadArtwork(_ list: NSAppleEventDescriptor, from player: Player) async {
        guard let trackID = track?.id, artworkTrackID != trackID else { return }
        artworkTrackID = trackID
        var image: NSImage?
        switch player {
        case .spotify:
            image = await Self.spotifyArtwork(urlString: list.item(7)?.stringValue, trackID: trackID)
        case .music:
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

    func togglePlayPause() { control("playpause", optimistic: { $0.isPlaying.toggle() }) }
    func nextTrack() { control("next track") }
    func previousTrack() { control("previous track") }

    func seek(to seconds: Double) {
        position = seconds
        positionUpdatedAt = Date()
        control("set player position to \(seconds)")
    }

    private func control(_ command: String, optimistic: ((NowPlayingService) -> Void)? = nil) {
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
