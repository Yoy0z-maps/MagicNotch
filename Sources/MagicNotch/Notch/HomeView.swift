import MagicNotchCore
import SwiftUI

/// 홈 탭: (재생 중이면) 미디어 카드 또는 시계, 상태 줄, 최근 클립보드
struct HomeView: View {
    @Bindable var model: NotchViewModel

    private var services: AppServices { model.services }

    /// 크기 프리셋에 따라 왼쪽 칸 폭을 맞춘다
    private var leftWidth: CGFloat {
        min(280, max(200, model.geometry.expandedSize.width * 0.42))
    }

    var body: some View {
        if services.settings.homeShowsMusicOnly {
            MusicOnlyHome(services: services, compact: model.geometry.expandedSize.height < 260)
        } else {
            fullHome
        }
    }

    private var fullHome: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                if services.settings.mediaEnabled, services.media.track != nil {
                    MediaCard(media: services.media)
                } else {
                    ClockView(compact: model.geometry.expandedSize.height < 260)
                }
                Spacer(minLength: 0)
                StatusList(services: services)
            }
            .frame(width: leftWidth, alignment: .leading)

            Divider().overlay(Color.white.opacity(0.12))

            RecentClipboard(model: model)
                .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}

/// 음악만 보기 (Small 크기 기본값). 재생 중이 아니면 시계와 플레이어 열기 버튼.
private struct MusicOnlyHome: View {
    let services: AppServices
    let compact: Bool

    var body: some View {
        if services.settings.mediaEnabled, services.media.track != nil {
            LargeMediaPlayer(media: services.media)
        } else {
            HStack(spacing: 18) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.07))
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(.white.opacity(0.35))
                    }
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 150, maxHeight: 150)

                VStack(alignment: .leading, spacing: 8) {
                    ClockView(compact: compact)
                    Text(services.settings.mediaEnabled ? "재생 중인 음악이 없습니다" : "음악 표시가 꺼져 있습니다 (설정 → 미디어·HUD)")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.5))
                    if services.settings.mediaEnabled {
                        HStack(spacing: 8) {
                            ForEach(NowPlayingService.Player.allCases.filter(\.isInstalled), id: \.self) { player in
                                Button {
                                    player.open()
                                } label: {
                                    Label("\(player.displayName) 열기", systemImage: "play.circle")
                                        .font(.system(size: 11, weight: .medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.white.opacity(0.1), in: Capsule())
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.white.opacity(0.85))
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: .infinity)
        }
    }
}

private struct RecentClipboard: View {
    @Bindable var model: NotchViewModel

    var body: some View {
        let clipboard = model.services.clipboard
        let maxRows = model.geometry.expandedSize.height < 260 ? 3 : (model.geometry.expandedSize.height < 300 ? 4 : 5)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("최근 복사")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                Button("모두 보기") {
                    model.tab = .clipboard
                    NotchEvents.didShow(.clipboard)
                }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }
            let recent = Array(clipboard.results(query: "", filter: .all).prefix(maxRows))
            if recent.isEmpty {
                Text("아직 복사한 내용이 없습니다.\n⇧⌘V로 언제든 클립보드를 열 수 있어요.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .multilineTextAlignment(.center)
            } else {
                ForEach(recent) { item in
                    ClipboardRow(item: item, index: nil, isSelected: false, model: model, compact: true)
                        .onTapGesture { model.choose(item) }
                }
                Spacer(minLength: 0)
            }
        }
    }
}

private struct ClockView: View {
    var compact = false

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: 2) {
                Text(context.date, format: .dateTime.hour().minute())
                    .font(.system(size: compact ? 26 : 34, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                Text(context.date, format: .dateTime.month(.wide).day().weekday(.wide))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
    }
}

/// 배터리 · 네트워크/VPN · 출력 장치 · 트레이
private struct StatusList: View {
    let services: AppServices

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            let battery = services.battery
            if battery.hasBattery {
                StatusRow(
                    symbol: battery.symbolName,
                    tint: battery.level <= 20 && !battery.isPluggedIn ? .red : .green,
                    text: "\(battery.level)%",
                    detail: batteryDetail(battery)
                )
            }

            let network = services.network
            StatusRow(
                symbol: network.connection.symbolName,
                tint: network.connection == .offline ? .red : .white,
                text: network.connection.title,
                detail: network.isVPNActive ? String(localized: "VPN 켜짐") : nil,
                detailTint: .green
            )

            if let device = services.audio.device {
                StatusRow(
                    symbol: device.symbolName,
                    tint: .white,
                    text: device.name,
                    detail: services.audio.bluetoothBattery?.summary
                        ?? (services.audio.isMuted ? String(localized: "음소거") : services.audio.volume.formatted(.percent.precision(.fractionLength(0))))
                )
            }

            if !services.tray.items.isEmpty {
                StatusRow(symbol: "tray.full", tint: .white, text: String(localized: "트레이 파일 \(services.tray.items.count)개"), detail: nil)
            }
        }
    }

    private func batteryDetail(_ battery: BatteryMonitor) -> String? {
        // 남은 시간은 시스템 언어에 맞춰 "1시간 5분", "1 hr, 5 min"처럼 표시
        let time = battery.minutesRemaining.map { m in
            Duration.seconds(m * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
        }
        if battery.isCharging { return time.map { String(localized: "충전 중 · \($0)") } ?? String(localized: "충전 중") }
        if battery.isPluggedIn { return String(localized: "전원 연결됨") }
        return time.map { String(localized: "\($0) 남음") }
    }
}

private struct StatusRow: View {
    let symbol: String
    let tint: Color
    let text: String
    let detail: String?
    var detailTint: Color = .white.opacity(0.45)

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 11))
                .foregroundStyle(tint)
                .frame(width: 18)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .truncationMode(.middle)
            if let detail {
                Text(detail)
                    .font(.system(size: 10))
                    .foregroundStyle(detailTint)
                    .lineLimit(1)
            }
        }
    }
}
