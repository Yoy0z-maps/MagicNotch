import SwiftUI

/// 청소 중 화면 전체를 덮는 안내
struct KeyCleanOverlay: View {
    let session: KeyCleanSession
    @State private var holding = false

    var body: some View {
        ZStack {
            Rectangle().fill(.black.opacity(0.55))
            VStack(spacing: 18) {
                Image(systemName: "keyboard")
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(.white)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(.cyan)
                            .offset(x: 20, y: -14)
                    }
                Text(verbatim: L("키보드 청소 중"))
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                Text(verbatim: L("키 입력을 모두 막았습니다. 마음껏 닦으세요."))
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.75))
                HStack(spacing: 16) {
                    Label {
                        Text(verbatim: L("막은 키 \(session.blockedCount)개")).monospacedDigit()
                    } icon: {
                        Image(systemName: "hand.raised.fill")
                    }
                    if let endsAt = session.endsAt {
                        Label {
                            HStack(spacing: 4) {
                                Text(verbatim: L("자동으로 끝남"))
                                Text(timerInterval: Date()...max(Date(), endsAt), countsDown: true).monospacedDigit()
                            }
                        } icon: {
                            Image(systemName: "timer")
                        }
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))

                HoldToEndButton(seconds: session.settings.holdSeconds) { session.stop() }
                    .padding(.top, 10)
                Text(verbatim: L("전원 버튼과 Touch ID는 막을 수 없습니다. 트랙패드는 그대로 쓸 수 있습니다."))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .padding(48)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .environment(\.colorScheme, .dark)
        }
        .ignoresSafeArea()
    }
}

/// 누르고 있으면 채워지다가 다 차면 끝낸다 (닦다가 트랙패드를 건드려도 끝나지 않게)
struct HoldToEndButton: View {
    let seconds: Double
    let action: () -> Void
    @State private var progress: CGFloat = 0

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.white.opacity(0.14))
            Capsule().fill(Color.cyan.opacity(0.85))
                .frame(width: 260 * progress)
            Text(verbatim: L("누르고 있으면 끝냅니다"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 260)
        }
        .frame(width: 260, height: 44)
        .clipShape(Capsule())
        .contentShape(Capsule())
        .onLongPressGesture(minimumDuration: seconds, maximumDistance: 60) {
            action()
        } onPressingChanged: { pressing in
            withAnimation(pressing ? .linear(duration: seconds) : .easeOut(duration: 0.2)) {
                progress = pressing ? 1 : 0
            }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(L("키보드 청소 끝내기"))
    }
}

/// 노치 안의 키보드 청소 화면
struct KeyCleanPanelView: View {
    let session: KeyCleanSession
    let isTrusted: () -> Bool
    let start: () -> Void
    let requestPermission: () -> Void
    @State private var trusted = true

    var body: some View {
        @Bindable var settings = session.settings
        HStack(alignment: .center, spacing: 16) {
            Button {
                if trusted { start() } else { requestPermission() }
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 26, weight: .regular))
                    Text(verbatim: trusted ? L("청소 시작") : L("권한 허용"))
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(trusted ? Color.black.opacity(0.8) : .white)
                .frame(width: 96, height: 86)
                .background(trusted ? Color.cyan : Color.orange.opacity(0.85),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: L("키보드를 닦는 동안 키 입력을 막습니다"))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(verbatim: trusted ? L("끝낼 때는 화면의 버튼을 누르고 있으세요.")
                                       : L("키 입력을 막으려면 손쉬운 사용 권한이 필요합니다."))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
                HStack(spacing: 6) {
                    Text(verbatim: L("자동 끝내기"))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                    ForEach(KeyCleanSettings.autoStopChoices, id: \.self) { seconds in
                        let selected = settings.autoStopSeconds == seconds
                        Button { settings.autoStopSeconds = seconds } label: {
                            Text(verbatim: keyCleanChoiceTitle(seconds))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(selected ? Color.black.opacity(0.85) : .white.opacity(0.8))
                                .padding(.horizontal, 8)
                                .frame(height: 22)
                                .background(selected ? Color.cyan : Color.white.opacity(0.1), in: Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxHeight: .infinity)
        .onAppear { trusted = isTrusted() }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in trusted = isTrusted() }
    }
}

/// "직접", "30초", "1분"
func keyCleanChoiceTitle(_ seconds: Int) -> String {
    guard seconds > 0 else { return L("직접") }
    return Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated))
}
