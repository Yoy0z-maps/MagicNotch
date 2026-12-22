import SwiftUI

/// 앨범 아트 (없으면 앱 아이콘)
struct ArtworkView: View {
    let media: NowPlayingService
    var cornerRadius: CGFloat = 8

    var body: some View {
        Color.clear
            .overlay {
                if let artwork = media.artwork {
                    Image(nsImage: artwork).resizable().aspectRatio(contentMode: .fill)
                } else if let player = media.track?.player, let icon = AppIconCache.icon(forBundleID: player.rawValue) {
                    Image(nsImage: icon).resizable().aspectRatio(contentMode: .fit).padding(4)
                        .background(Color.white.opacity(0.08))
                } else {
                    Image(systemName: "music.note")
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.white.opacity(0.08))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// 재생 중 이퀄라이저 막대 (4번/초만 갱신해 가볍게)
struct EqualizerBars: View {
    let isPlaying: Bool
    var color: Color = .green

    var body: some View {
        Group {
            if isPlaying {
                TimelineView(.periodic(from: .now, by: 0.28)) { context in
                    let seed = context.date.timeIntervalSinceReferenceDate
                    bars { height($0, seed) }
                        .animation(.easeInOut(duration: 0.28), value: seed)
                }
            } else {
                // 멈춰 있으면 갱신할 필요가 없다
                bars { _ in 3 }
            }
        }
        .frame(height: 14)
    }

    private func bars(_ height: @escaping (Int) -> CGFloat) -> some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(color)
                    .frame(width: 2.5, height: height(index))
            }
        }
    }

    private func height(_ index: Int, _ seed: Double) -> CGFloat {
        let value = sin(seed * (2.1 + Double(index) * 0.7) + Double(index) * 1.3)
        return 4 + CGFloat((value + 1) / 2) * 10
    }
}

/// 접힌 노치 양옆: 왼쪽 앨범 아트, 오른쪽 이퀄라이저
struct LiveActivityView: View {
    let media: NowPlayingService
    let collapsedWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            ArtworkView(media: media, cornerRadius: 5)
                .frame(width: 22, height: 22)
                .frame(maxWidth: .infinity)
            Color.clear.frame(width: collapsedWidth)
            EqualizerBars(isPlaying: media.isPlaying)
                .frame(maxWidth: .infinity)
        }
        .frame(maxHeight: .infinity)
    }
}

/// 홈 탭의 재생 카드
struct MediaCard: View {
    let media: NowPlayingService

    var body: some View {
        if let track = media.track {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    ArtworkView(media: media)
                        .frame(width: 54, height: 54)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(track.artist.isEmpty ? track.album : track.artist)
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            EqualizerBars(isPlaying: media.isPlaying, color: .white.opacity(0.5))
                                .scaleEffect(0.7, anchor: .leading)
                            Text(track.player.displayName)
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                    }
                }
                ProgressRow(media: media, duration: track.duration)
                HStack(spacing: 22) {
                    Spacer()
                    ControlButton(symbol: "backward.fill", size: 13) { media.previousTrack() }
                    ControlButton(symbol: media.isPlaying ? "pause.fill" : "play.fill", size: 18) { media.togglePlayPause() }
                    ControlButton(symbol: "forward.fill", size: 13) { media.nextTrack() }
                    Spacer()
                }
                if media.needsAutomationPermission {
                    Button("앨범 아트·제어를 쓰려면 자동화 권한 허용") {
                        NowPlayingService.openAutomationSettings()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10))
                    .foregroundStyle(.orange)
                }
            }
        }
    }
}

private struct ProgressRow: View {
    let media: NowPlayingService
    let duration: Double?

    var fontSize: CGFloat = 9

    var body: some View {
        if media.isPlaying {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                row(media.currentPosition(at: context.date))
            }
        } else {
            row(media.currentPosition())
        }
    }

    private func row(_ position: Double) -> some View {
        HStack(spacing: 6) {
            Text(format(position))
            if let duration, duration > 0 {
                LevelBar(value: position / duration, tint: .white.opacity(0.85))
                    .frame(height: fontSize > 9 ? 4 : 3)
                Text("-" + format(max(0, duration - position)))
            } else {
                Spacer()
            }
        }
        .font(.system(size: fontSize, weight: .medium).monospacedDigit())
        .foregroundStyle(.white.opacity(0.45))
    }

    private func format(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

private struct ControlButton: View {
    let symbol: String
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: max(28, size + 10), height: max(24, size + 6))
                .contentShape(Rectangle())
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
    }
}

/// 홈 탭 "음악만" 보기: 앨범 아트와 재생 버튼을 크게
struct LargeMediaPlayer: View {
    let media: NowPlayingService

    var body: some View {
        if let track = media.track {
            HStack(alignment: .center, spacing: 18) {
                ArtworkView(media: media, cornerRadius: 14)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 170, maxHeight: 170)
                    .shadow(color: .black.opacity(0.4), radius: 10, y: 4)

                VStack(alignment: .leading, spacing: 6) {
                    Spacer(minLength: 0)
                    Text(track.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text([track.artist, track.album].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        EqualizerBars(isPlaying: media.isPlaying, color: .white.opacity(0.5))
                            .scaleEffect(0.75, anchor: .leading)
                        Text(track.player.displayName)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.35))
                    }
                    Spacer(minLength: 4)
                    ProgressRow(media: media, duration: track.duration, fontSize: 10)
                    HStack(spacing: 30) {
                        Spacer()
                        ControlButton(symbol: "backward.fill", size: 17) { media.previousTrack() }
                        ControlButton(symbol: media.isPlaying ? "pause.fill" : "play.fill", size: 26) { media.togglePlayPause() }
                        ControlButton(symbol: "forward.fill", size: 17) { media.nextTrack() }
                        Spacer()
                    }
                    if media.needsAutomationPermission {
                        Button("앨범 아트·제어를 쓰려면 자동화 권한 허용") {
                            NowPlayingService.openAutomationSettings()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10))
                        .foregroundStyle(.orange)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
