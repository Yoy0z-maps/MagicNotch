import StopwatchCore
import SwiftUI

/// 노치 안의 스톱워치·포모도로·타이머 화면
struct StopwatchPanelView: View {
    let model: StopwatchModel

    var body: some View {
        @Bindable var settings = model.settings
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 4) {
                ForEach(StopwatchMode.allCases) { mode in
                    let selected = settings.mode == mode
                    Button { settings.mode = mode } label: {
                        Label(mode.title, systemImage: mode.symbol)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(selected ? .white : .white.opacity(0.55))
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .background(selected ? Color.white.opacity(0.16) : .clear, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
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
    }
}

// MARK: 스톱워치

private struct StopwatchPane: View {
    let model: StopwatchModel

    var body: some View {
        let watch = model.stopwatch
        HStack(alignment: .top, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                TimelineView(.animation(minimumInterval: 0.05, paused: !watch.isRunning)) { context in
                    Text(verbatim: TimeText.clock(watch.elapsed(at: context.date), hundredths: true))
                        .font(.system(size: 40, weight: .light).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                HStack(spacing: 10) {
                    RoundButton(symbol: watch.isRunning ? "flag.fill" : "arrow.counterclockwise",
                                help: watch.isRunning ? L("랩") : L("재설정")) { model.lapOrReset() }
                        .disabled(!watch.isRunning && watch.elapsed(at: Date()) == 0)
                    RoundButton(symbol: watch.isRunning ? "pause.fill" : "play.fill",
                                help: watch.isRunning ? L("일시정지") : L("시작"), prominent: true) { model.toggleStopwatch() }
                }
            }
            if !watch.laps.isEmpty {
                ScrollView {
                    VStack(spacing: 3) {
                        ForEach(Array(zip(watch.lapSplits.indices, watch.lapSplits)).reversed(), id: \.0) { index, split in
                            HStack {
                                Text(verbatim: L("랩 \(index + 1)")).foregroundStyle(.white.opacity(0.5))
                                Spacer()
                                Text(verbatim: TimeText.clock(split, hundredths: true)).foregroundStyle(.white.opacity(0.9))
                            }
                            .font(.system(size: 12).monospacedDigit())
                            .padding(.horizontal, 10)
                            .frame(height: 22)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                    }
                }
                .scrollIndicators(.never)
                .frame(maxWidth: 200)
            }
        }
    }
}

// MARK: 포모도로

private struct PomodoroPane: View {
    let model: StopwatchModel

    var body: some View {
        let pomodoro = model.pomodoro
        let focus = pomodoro.phase == .focus
        let tint: Color = focus ? .red : .green
        HStack(spacing: 20) {
            CountdownRing(countdown: pomodoro.countdown, tint: tint)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(verbatim: phaseTitle(pomodoro.phase))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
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
                HStack(spacing: 10) {
                    RoundButton(symbol: pomodoro.countdown.isRunning ? "pause.fill" : "play.fill",
                                help: pomodoro.countdown.isRunning ? L("일시정지") : L("시작"), prominent: true, tint: tint) {
                        model.togglePomodoro()
                    }
                    RoundButton(symbol: "forward.end.fill", help: L("다음 단계로")) { model.skipPhase() }
                    RoundButton(symbol: "arrow.counterclockwise", help: L("처음부터")) { model.resetPomodoro() }
                }
            }
            Spacer(minLength: 0)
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
    private let presets = [1, 3, 5, 10, 15, 30, 60]

    var body: some View {
        let timer = model.timer
        HStack(spacing: 20) {
            CountdownRing(countdown: timer, tint: .orange)
            VStack(alignment: .leading, spacing: 8) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(40), spacing: 5), count: 4), alignment: .leading, spacing: 5) {
                    ForEach(presets, id: \.self) { minutes in
                        let selected = model.settings.timerMinutes == minutes
                        Button { model.setTimer(minutes: minutes) } label: {
                            Text(verbatim: L("\(minutes)분"))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(selected ? Color.black.opacity(0.85) : .white.opacity(0.8))
                                .frame(width: 40, height: 22)
                                .background(selected ? Color.orange : Color.white.opacity(0.1), in: Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(timer.isRunning)
                    }
                }
                HStack(spacing: 10) {
                    RoundButton(symbol: timer.isRunning ? "pause.fill" : "play.fill",
                                help: timer.isRunning ? L("일시정지") : L("시작"), prominent: true) { model.toggleTimer() }
                    RoundButton(symbol: "arrow.counterclockwise", help: L("재설정")) { model.resetTimer() }
                    Stepper(value: Binding(get: { model.settings.timerMinutes }, set: { model.setTimer(minutes: $0) }),
                            in: 1...600) { EmptyView() }
                        .labelsHidden()
                        .controlSize(.small)
                        .disabled(timer.isRunning)
                        .help(L("1분씩 바꾸기"))
                }
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: 공통

/// 남은 시간과 진행 고리
private struct CountdownRing: View {
    let countdown: Countdown
    let tint: Color

    var body: some View {
        TimelineView(.periodic(from: .now, by: countdown.isRunning ? 1 : 3600)) { context in
            let remaining = countdown.remaining(at: context.date)
            ZStack {
                Circle().stroke(Color.white.opacity(0.12), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: countdown.fractionRemaining(at: context.date))
                    .stroke(tint, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: remaining)
                Text(verbatim: TimeText.clock(remaining.rounded(.up)))
                    .font(.system(size: 22, weight: .medium).monospacedDigit())
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
                    .padding(10)
            }
            .frame(width: 96, height: 96)
        }
    }
}

private struct RoundButton: View {
    let symbol: String
    let help: String
    var prominent = false
    var tint: Color = .orange
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(prominent ? Color.black.opacity(0.8) : .white.opacity(0.85))
                .frame(width: 34, height: 34)
                .background(prominent ? tint : Color.white.opacity(0.12), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}
