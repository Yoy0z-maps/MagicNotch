import SwiftUI

struct StopwatchSettingsView: View {
    @Bindable var settings: StopwatchSettings

    var body: some View {
        Form {
            Section {
                stepper(L("집중"), value: $settings.focusMinutes, range: 1...120)
                stepper(L("짧은 휴식"), value: $settings.shortBreakMinutes, range: 1...60)
                stepper(L("긴 휴식"), value: $settings.longBreakMinutes, range: 1...120)
                Stepper(value: $settings.rounds, in: 1...12) {
                    LabeledContent(L("긴 휴식 전 집중 횟수"), value: L("\(settings.rounds)번"))
                }
                Toggle(L("집중이 끝나면 휴식 바로 시작"), isOn: $settings.autoStartBreaks)
                Toggle(L("휴식이 끝나면 집중 바로 시작"), isOn: $settings.autoStartFocus)
            } header: {
                Text(L("포모도로"))
            } footer: {
                Text(L("집중과 짧은 휴식을 번갈아 하고, 정한 횟수만큼 집중하면 길게 쉽니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("알림")) {
                Toggle(L("끝나면 소리 내기"), isOn: $settings.playSound)
                Toggle(L("흐르는 동안 접힌 노치 옆에 시간 표시"), isOn: $settings.showLiveActivity)
            }

            Section(L("사용법")) {
                Label(L("노치를 펼치고 위쪽 막대의 스톱워치 버튼을 누릅니다."), systemImage: "1.circle")
                Label(L("스톱워치·포모도로·타이머 중에서 고르고 ▶를 누릅니다. 노치를 접어도 계속 흐릅니다."), systemImage: "2.circle")
                Label(L("포모도로 단계나 타이머가 끝나면 노치에 알리고 소리를 냅니다. 접힌 노치 옆 시간을 누르면 이 화면이 열립니다."), systemImage: "3.circle")
            }
        }
        .formStyle(.grouped)
    }

    private func stepper(_ title: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        Stepper(value: value, in: range) {
            LabeledContent(title, value: L("\(value.wrappedValue)분"))
        }
    }
}
