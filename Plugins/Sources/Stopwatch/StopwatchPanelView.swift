import StopwatchCore
import SwiftUI

/// 노치 안의 스톱워치·포모도로·타이머 화면
/// 위: 모드와 소리 / 왼쪽: 시간과 조작 / 오른쪽: 랩 또는 시간 설정 (노치에서 바로 바꾼다)
struct StopwatchPanelView: View {
    let model: StopwatchModel

    var body: some View {
        @Bindable var settings = model.settings
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(StopwatchMode.allCases) { mode in
                    let selected = settings.mode == mode
                    Button { settings.mode = mode } label: {
                        Label(mode.title, systemImage: mode.symbol)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .foregroundStyle(selected ? .white : .white.opacity(0.55))
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .background(selected ? Color.white.opacity(0.16) : .clear, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 4)
                Button { settings.playSound.toggle() } label: {
                    Image(systemName: settings.playSound ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(settings.playSound ? 0.8 : 0.45))
                        .frame(width: 26, height: 24)
                        .background(Color.white.opacity(0.08), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help(settings.playSound ? L("끝나면 소리 내기: 켬") : L("끝나면 소리 내기: 끔"))
                .accessibilityLabel(L("끝나면 소리 내기"))
            }
            Group {
                switch settings.mode {
                case .stopwatch: StopwatchPane(model: model)
                case .pomodoro: PomodoroPane(model: model)
                case .timer: TimerPane(model: model)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 왼쪽(시간)과 오른쪽 카드로 나눈다. 오른쪽 카드는 너비의 약 45%
private struct SplitPane<Main: View, Side: View>: View {
    @ViewBuilder let main: Main
    @ViewBuilder let side: Side

    var body: some View {
        GeometryReader { proxy in
            HStack(alignment: .top, spacing: 10) {
                main
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                side
                    .padding(10)
                    .frame(width: max(170, proxy.size.width * 0.45))
                    .frame(maxHeight: .infinity, alignment: .topLeading)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
}

// MARK: 스톱워치

private struct StopwatchPane: View {
    let model: StopwatchModel

    var body: some View {
        let watch = model.stopwatch
        SplitPane {
            VStack(spacing: 12) {
                TimelineView(.animation(minimumInterval: 0.05, paused: !watch.isRunning)) { context in
                    Text(verbatim: TimeText.clock(watch.elapsed(at: context.date), hundredths: true))
                        .font(.system(size: 60, weight: .light).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .frame(maxHeight: 74)
                }
                HStack(spacing: 12) {
                    RoundButton(symbol: watch.isRunning ? "flag.fill" : "arrow.counterclockwise",
                                help: watch.isRunning ? L("랩") : L("재설정")) { model.lapOrReset() }
                        .disabled(!watch.isRunning && watch.elapsed(at: Date()) == 0)
                    RoundButton(symbol: watch.isRunning ? "pause.fill" : "play.fill",
                                help: watch.isRunning ? L("일시정지") : L("시작"), prominent: true, large: true) { model.toggleStopwatch() }
                }
            }
        } side: {
            VStack(alignment: .leading, spacing: 6) {
                SideTitle(symbol: "flag", text: L("랩 기록"))
                if watch.laps.isEmpty {
                    Text(verbatim: L("흐르는 동안 깃발을 누르면 구간 시간을 여기에 적습니다."))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.45))
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ScrollView {
                        VStack(spacing: 3) {
                            ForEach(Array(zip(watch.lapSplits.indices, watch.lapSplits)).reversed(), id: \.0) { index, split in
                                HStack {
                                    Text(verbatim: L("랩 \(index + 1)")).foregroundStyle(.white.opacity(0.5))
                                    Spacer()
                                    Text(verbatim: TimeText.clock(split, hundredths: true)).foregroundStyle(.white.opacity(0.9))
                                }
                                .font(.system(size: 12).monospacedDigit())
                                .padding(.horizontal, 8)
                                .frame(height: 22)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                        }
                    }
                    .scrollIndicators(.never)
                }
            }
        }
    }
}

// MARK: 포모도로

private struct PomodoroPane: View {
    let model: StopwatchModel

    var body: some View {
        @Bindable var settings = model.settings
        let pomodoro = model.pomodoro
        let focus = pomodoro.phase == .focus
        let tint: Color = focus ? .red : .green
        SplitPane {
            HStack(spacing: 14) {
                CountdownRing(countdown: pomodoro.countdown, tint: tint)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text(verbatim: phaseTitle(pomodoro.phase))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(verbatim: "\(pomodoro.focusNumber)/\(pomodoro.config.roundsBeforeLongBreak)")
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    HStack(spacing: 5) {
                        ForEach(0..<max(1, pomodoro.config.roundsBeforeLongBreak), id: \.self) { index in
                            Circle()
                                .fill(index < pomodoro.completedFocus ? Color.red : Color.white.opacity(0.18))
                                .frame(width: 7, height: 7)
                        }
                    }
                    HStack(spacing: 8) {
                        RoundButton(symbol: pomodoro.countdown.isRunning ? "pause.fill" : "play.fill",
                                    help: pomodoro.countdown.isRunning ? L("일시정지") : L("시작"), prominent: true, tint: tint) {
                            model.togglePomodoro()
                        }
                        RoundButton(symbol: "forward.end.fill", help: L("다음 단계로")) { model.skipPhase() }
                        RoundButton(symbol: "arrow.counterclockwise", help: L("처음부터")) { model.resetPomodoro() }
                    }
                }
                .layoutPriority(1)
            }
        } side: {
            RoomyStack(threshold: 196) {
                SideTitle(symbol: "slider.horizontal.3", text: L("시간 설정"))
                MinuteStepper(title: L("집중"), value: $settings.focusMinutes, range: 1...120, step: 5)
                MinuteStepper(title: L("짧은 휴식"), value: $settings.shortBreakMinutes, range: 1...60, step: 1)
                MinuteStepper(title: L("긴 휴식"), value: $settings.longBreakMinutes, range: 1...120, step: 5)
                ValueStepper(title: L("집중 횟수"), value: L("\(settings.rounds)번"),
                             canDecrease: settings.rounds > 1, canIncrease: settings.rounds < 12,
                             decrease: { settings.rounds -= 1 }, increase: { settings.rounds += 1 })
                    .help(L("긴 휴식 전 집중 횟수"))
            } extra: {
                MiniToggle(title: L("집중이 끝나면 휴식 바로 시작"), isOn: $settings.autoStartBreaks)
                MiniToggle(title: L("휴식이 끝나면 집중 바로 시작"), isOn: $settings.autoStartFocus)
            }
        }
    }

    private func phaseTitle(_ phase: PomodoroPhase) -> String {
        switch phase {
        case .focus: L("집중")
        case .shortBreak: L("짧은 휴식")
        case .longBreak: L("긴 휴식")
        }
    }
}

// MARK: 타이머

private struct TimerPane: View {
    let model: StopwatchModel
    private let presets = [1, 3, 5, 10, 15, 30, 45, 60]

    var body: some View {
        let timer = model.timer
        SplitPane {
            HStack(spacing: 14) {
                CountdownRing(countdown: timer, tint: .orange)
                VStack(spacing: 10) {
                    RoundButton(symbol: timer.isRunning ? "pause.fill" : "play.fill",
                                help: timer.isRunning ? L("일시정지") : L("시작"), prominent: true, large: true) { model.toggleTimer() }
                    RoundButton(symbol: "arrow.counterclockwise", help: L("재설정")) { model.resetTimer() }
                }
            }
        } side: {
            RoomyStack(threshold: 170) {
                SideTitle(symbol: "timer", text: L("시간 설정"))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
                    ForEach(presets, id: \.self) { minutes in
                        let selected = model.settings.timerMinutes == minutes
                        Button { model.setTimer(minutes: minutes) } label: {
                            Text(verbatim: L("\(minutes)분"))
                                .font(.system(size: 11, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .foregroundStyle(selected ? Color.black.opacity(0.85) : .white.opacity(0.8))
                                .frame(maxWidth: .infinity)
                                .frame(height: 22)
                                .background(selected ? Color.orange : Color.white.opacity(0.1), in: Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(timer.isRunning)
                        .opacity(timer.isRunning ? 0.45 : 1)
                    }
                }
                ValueStepper(title: L("직접 정하기"), value: L("\(model.settings.timerMinutes)분"),
                             canDecrease: model.settings.timerMinutes > 1, canIncrease: model.settings.timerMinutes < 600,
                             decrease: { model.setTimer(minutes: model.settings.timerMinutes - 1) },
                             increase: { model.setTimer(minutes: model.settings.timerMinutes + 1) })
                    .disabled(timer.isRunning)
                    .opacity(timer.isRunning ? 0.45 : 1)
            } extra: {
                MiniToggle(title: L("접힌 노치 옆에 시간 표시"), isOn: Bindable(model.settings).showLiveActivity)
                    .help(L("흐르는 동안 접힌 노치 옆에 시간 표시"))
            }
        }
    }
}

// MARK: 오른쪽 카드 부품

/// 위에서부터 쌓고, 높이가 넉넉하면(threshold 이상) 맨 아래에 extra도 보인다
private struct RoomyStack<Content: View, Extra: View>: View {
    let threshold: CGFloat
    @ViewBuilder let content: Content
    @ViewBuilder let extra: Extra

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 6) {
                content
                Spacer(minLength: 0)
                if proxy.size.height >= threshold {
                    extra
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }
}

private struct MiniToggle: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(verbatim: title)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
    }
}

private struct SideTitle: View {
    let symbol: String
    let text: String

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.white.opacity(0.6))
            .lineLimit(1)
    }
}

/// 분 단위 값: −/+ 를 누르면 step분씩 (1분 아래·위 끝은 1분씩)
private struct MinuteStepper: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int

    var body: some View {
        ValueStepper(title: title, value: L("\(value)분"),
                     canDecrease: value > range.lowerBound, canIncrease: value < range.upperBound,
                     decrease: { value = max(range.lowerBound, value <= step ? value - 1 : value - step) },
                     increase: { value = min(range.upperBound, value < step ? value + 1 : value + step) })
    }
}

/// 이름 · − 값 +
private struct ValueStepper: View {
    let title: String
    let value: String
    let canDecrease: Bool
    let canIncrease: Bool
    let decrease: () -> Void
    let increase: () -> Void

    var body: some View {
        HStack(spacing: 5) {
            Text(verbatim: title)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            stepButton("minus", L("줄이기"), enabled: canDecrease, action: decrease)
            Text(verbatim: value)
                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .frame(minWidth: 40)
            stepButton("plus", L("늘리기"), enabled: canIncrease, action: increase)
        }
        .frame(height: 24)
    }

    private func stepButton(_ symbol: String, _ help: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(enabled ? 0.85 : 0.3))
                .frame(width: 20, height: 20)
                .background(Color.white.opacity(0.1), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .help(help)
        .accessibilityLabel(help)
    }
}

// MARK: 공통

/// 남은 시간과 진행 고리 (쓸 수 있는 높이에 맞춰 커진다)
private struct CountdownRing: View {
    let countdown: Countdown
    let tint: Color

    var body: some View {
        TimelineView(.periodic(from: .now, by: countdown.isRunning ? 1 : 3600)) { context in
            let remaining = countdown.remaining(at: context.date)
            GeometryReader { proxy in
                let side = min(proxy.size.width, proxy.size.height)
                ZStack {
                    Circle().stroke(Color.white.opacity(0.12), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: countdown.fractionRemaining(at: context.date))
                        .stroke(tint, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: remaining)
                    Text(verbatim: TimeText.clock(remaining.rounded(.up)))
                        .font(.system(size: max(18, side * 0.22), weight: .medium).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(side * 0.12)
                }
                .frame(width: side, height: side)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(minWidth: 84, maxWidth: 150, minHeight: 84, maxHeight: 150)
        }
    }
}

private struct RoundButton: View {
    let symbol: String
    let help: String
    var prominent = false
    var tint: Color = .orange
    var large = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: large ? 16 : 13, weight: .bold))
                .foregroundStyle(prominent ? Color.black.opacity(0.8) : .white.opacity(0.85))
                .frame(width: large ? 44 : 34, height: large ? 44 : 34)
                .background(prominent ? tint : Color.white.opacity(0.12), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}
