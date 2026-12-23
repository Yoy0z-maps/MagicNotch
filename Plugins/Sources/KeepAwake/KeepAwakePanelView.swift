import KeepAwakeCore
import SwiftUI

/// 노치 안의 잠자기 방지 화면: 큰 버튼, 상태, 시간 고르기
struct KeepAwakePanelView: View {
    let model: KeepAwakeModel

    var body: some View {
        @Bindable var settings = model.settings
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Button { model.toggle() } label: {
                    ZStack {
                        Circle().fill(model.isActive ? Color.orange : Color.white.opacity(0.1))
                        Image(systemName: model.isActive ? "cup.and.heat.waves.fill" : "cup.and.saucer")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(model.isActive ? Color.black.opacity(0.8) : Color.white.opacity(0.85))
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .frame(width: 60, height: 60)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(model.manualActive ? L("끄기") : L("켜기"))
                .accessibilityLabel(model.manualActive ? L("끄기") : L("켜기"))

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: model.isActive ? L("잠자기 방지 켜짐") : L("잠자기 방지 꺼짐"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    detail
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 6) {
                ForEach(KeepAwakeRules.presetMinutes, id: \.self) { minutes in
                    let selected = model.manualActive && model.manualMinutes == minutes
                    Button { model.turnOn(minutes: minutes) } label: {
                        Text(verbatim: minutes == 0 ? "∞" : keepAwakeDurationTitle(minutes))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(selected ? Color.black.opacity(0.85) : Color.white.opacity(0.8))
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .background(selected ? Color.orange : Color.white.opacity(0.1), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(keepAwakeDurationTitle(minutes))
                }
            }

            HStack(spacing: 8) {
                Toggle(isOn: $settings.allowDisplaySleep) {
                    Text(verbatim: L("화면은 꺼져도 됨"))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                Spacer()
                if settings.triggersEnabled, !settings.triggers.isEmpty {
                    Label {
                        Text(verbatim: L("앱 조건 \(settings.triggers.count)개"))
                    } icon: {
                        Image(systemName: "app.badge.checkmark")
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch model.reason {
        case .manual(let until?):
            HStack(spacing: 4) {
                Text(verbatim: L("남은 시간"))
                Text(timerInterval: Date()...max(Date(), until), countsDown: true).monospacedDigit()
            }
        case .manual(nil):
            Text(verbatim: L("끌 때까지 잠들지 않습니다"))
        case .app(let trigger):
            Text(verbatim: trigger.frontmostOnly ? L("\(trigger.name) 앱이 앞에 있어 잠들지 않습니다")
                                                 : L("\(trigger.name) 앱이 실행 중이라 잠들지 않습니다"))
        case nil:
            Text(verbatim: model.settings.defaultMinutes > 0
                 ? L("누르면 \(keepAwakeDurationTitle(model.settings.defaultMinutes)) 동안 잠들지 않습니다")
                 : L("누르면 끌 때까지 잠들지 않습니다"))
        }
    }
}
