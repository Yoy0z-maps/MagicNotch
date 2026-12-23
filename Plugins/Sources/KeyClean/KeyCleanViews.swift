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
        HStack(alignment: .top, spacing: 10) {
            // 왼쪽: 시작 (높이를 가득 쓰는 큰 버튼)
            Button {
                if trusted { start() } else { requestPermission() }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: trusted ? "keyboard" : "lock.shield")
                        .font(.system(size: 34, weight: .regular))
                    Text(verbatim: trusted ? L("청소 시작") : L("권한 허용"))
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .foregroundStyle(trusted ? Color.black.opacity(0.8) : .white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(trusted ? Color.cyan : Color.orange.opacity(0.85),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
            .frame(maxWidth: 170)

            // 오른쪽: 설명과 설정 (노치에서 바로 바꾼다). 높이가 모자라면(Small) 덜 중요한 안내를 뺀다
            GeometryReader { proxy in
                details(settings: settings, roomy: proxy.size.height >= 196)
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { trusted = isTrusted() }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in trusted = isTrusted() }
    }

    private func details(settings: KeyCleanSettings, roomy: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: L("키보드를 닦는 동안 키 입력을 막습니다"))
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(roomy ? 2 : 1)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
                if roomy || !trusted {
                Text(verbatim: trusted ? L("끝낼 때는 화면의 버튼을 누르고 있으세요.")
                                       : L("키 입력을 막으려면 손쉬운 사용 권한이 필요합니다."))
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 3)
                }

                Spacer(minLength: 6)

                VStack(alignment: .leading, spacing: 8) {
                    ChoiceRow(title: L("자동 끝내기"), choices: KeyCleanSettings.autoStopChoices, selection: settings.autoStopSeconds,
                              label: keyCleanChoiceTitle) { settings.autoStopSeconds = $0 }
                    ChoiceRow(title: L("끝내기 버튼을 누르고 있는 시간"), choices: KeyCleanSettings.holdChoices, selection: settings.holdSeconds,
                              label: keyCleanHoldTitle) { settings.holdSeconds = $0 }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                if roomy {
                Spacer(minLength: 8)

                Label {
                    Text(verbatim: L("전원 버튼과 Touch ID는 막을 수 없습니다. 트랙패드는 그대로 쓸 수 있습니다."))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "info.circle")
                }
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.45))
                }
        }
    }
}

/// 이름과 고르는 단추들 (단추가 많으면 다음 줄로)
private struct ChoiceRow<Value: Hashable>: View {
    let title: String
    let choices: [Value]
    let selection: Value
    let label: (Value) -> String
    let select: (Value) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            // 고를 것이 몇 개든 한 줄에 (좁으면 글자를 줄인다)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: choices.count), alignment: .leading, spacing: 4) {
                ForEach(choices, id: \.self) { value in
                    let selected = value == selection
                    Button { select(value) } label: {
                        Text(verbatim: label(value))
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(selected ? Color.black.opacity(0.85) : .white.opacity(0.8))
                            .padding(.horizontal, 2)
                            .frame(maxWidth: .infinity)
                            .frame(height: 22)
                            .background(selected ? Color.cyan : Color.white.opacity(0.1), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// "0.5초", "1.5초"
func keyCleanHoldTitle(_ seconds: Double) -> String {
    L("\(seconds.formatted(.number.precision(.fractionLength(0...1))))초")
}

/// "직접", "30초", "1분"
func keyCleanChoiceTitle(_ seconds: Int) -> String {
    guard seconds > 0 else { return L("직접") }
    return Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated))
}
