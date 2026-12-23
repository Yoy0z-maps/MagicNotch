import AppKit
import KeepAwakeCore
import SwiftUI

/// 노치 안의 잠자기 방지 화면
/// 왼쪽: 큰 버튼·상태·시간 고르기 / 오른쪽: 앱 조건 (노치에서 바로 더하고 빼기)
struct KeepAwakePanelView: View {
    let model: KeepAwakeModel

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            StatusCard(model: model)
            TriggersCard(model: model)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: 왼쪽: 켜고 끄기

private struct StatusCard: View {
    let model: KeepAwakeModel

    var body: some View {
        GeometryReader { proxy in
            content(roomy: proxy.size.height >= 214)
                .padding(12)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    /// roomy: Medium·Max처럼 높이가 넉넉하면 배터리 기준도 보인다
    private func content(roomy: Bool) -> some View {
        @Bindable var settings = model.settings
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Button { model.toggle() } label: {
                    ZStack {
                        Circle().fill(model.isActive ? Color.orange : Color.white.opacity(0.1))
                        Image(systemName: model.isActive ? "cup.and.heat.waves.fill" : "cup.and.saucer")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundStyle(model.isActive ? Color.black.opacity(0.8) : Color.white.opacity(0.85))
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .frame(width: 50, height: 50)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(model.manualActive ? L("끄기") : L("켜기"))
                .accessibilityLabel(model.manualActive ? L("끄기") : L("켜기"))

                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: model.isActive ? L("잠자기 방지 켜짐") : L("잠자기 방지 꺼짐"))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    detail
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            Spacer(minLength: 8)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 3), spacing: 5) {
                ForEach(KeepAwakeRules.presetMinutes, id: \.self) { minutes in
                    let selected = model.manualActive && model.manualMinutes == minutes
                    Button { model.turnOn(minutes: minutes) } label: {
                        Text(verbatim: minutes == 0 ? "∞" : keepAwakeDurationTitle(minutes))
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(selected ? Color.black.opacity(0.85) : Color.white.opacity(0.8))
                            .frame(maxWidth: .infinity)
                            .frame(height: 24)
                            .background(selected ? Color.orange : Color.white.opacity(0.1), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(keepAwakeDurationTitle(minutes))
                }
            }

            Spacer(minLength: 8)

            if roomy {
                BatteryFloorRow(value: $settings.batteryFloor)
                    .padding(.bottom, 6)
            }

            Toggle(isOn: $settings.allowDisplaySleep) {
                Text(verbatim: L("화면은 꺼져도 됨"))
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
            .help(L("화면은 평소처럼 꺼지고 Mac만 잠들지 않습니다"))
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

// MARK: 오른쪽: 앱 조건

private struct TriggersCard: View {
    let model: KeepAwakeModel
    /// 실행 중인 앱에서 고르는 중
    @State private var picking = false

    var body: some View {
        @Bindable var settings = model.settings
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "app.badge.checkmark")
                    .font(.system(size: 11, weight: .semibold))
                Text(verbatim: picking ? L("추가할 앱 고르기") : L("앱 조건"))
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                if picking {
                    Button { picking = false } label: {
                        Text(verbatim: L("완료"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .frame(height: 20)
                            .background(Color.white.opacity(0.14), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                } else {
                    Toggle(isOn: $settings.triggersEnabled) { EmptyView() }
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .help(L("앱 조건 사용"))
                }
            }
            .foregroundStyle(.white.opacity(0.6))

            if picking {
                AppPicker(apps: runningApps) { app in
                    add(app)
                    if runningApps.isEmpty { picking = false }
                }
            } else {
                list
                Button { picking = true } label: {
                    Label {
                        Text(verbatim: L("실행 중인 앱에서 추가"))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    } icon: {
                        Image(systemName: "plus")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .frame(height: 24)
                    .background(Color.white.opacity(0.1), in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(!settings.triggersEnabled)
                .opacity(settings.triggersEnabled ? 1 : 0.4)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var list: some View {
        let settings = model.settings
        if settings.triggers.isEmpty {
            Text(verbatim: L("앱을 추가하면 그 앱이 켜져 있는 동안 Mac이 잠들지 않습니다. 예: 발표 중인 Keynote, 회의 중인 Zoom."))
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(settings.triggers) { trigger in
                        TriggerRow(trigger: trigger,
                                   isActive: activeTriggerID == trigger.id,
                                   toggleMode: { setFrontmostOnly(!trigger.frontmostOnly, for: trigger) },
                                   remove: { settings.triggers.removeAll { $0.id == trigger.id } })
                    }
                }
            }
            .scrollIndicators(.never)
            .frame(maxHeight: .infinity)
            .disabled(!settings.triggersEnabled)
            .opacity(settings.triggersEnabled ? 1 : 0.4)
        }
    }

    private var activeTriggerID: AppTrigger.ID? {
        if case .app(let trigger) = model.reason { return trigger.id }
        return nil
    }

    private func setFrontmostOnly(_ value: Bool, for trigger: AppTrigger) {
        guard let index = model.settings.triggers.firstIndex(where: { $0.id == trigger.id }) else { return }
        model.settings.triggers[index].frontmostOnly = value
    }

    private var runningApps: [RunningApp] {
        let existing = Set(model.settings.triggers.map(\.bundleID))
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in
                app.bundleIdentifier.map { RunningApp(bundleID: $0, name: app.localizedName ?? $0, icon: app.icon) }
            }
            .filter { !existing.contains($0.bundleID) && $0.bundleID != Bundle.main.bundleIdentifier }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func add(_ app: RunningApp) {
        guard !model.settings.triggers.contains(where: { $0.bundleID == app.bundleID }) else { return }
        model.settings.triggers.append(AppTrigger(bundleID: app.bundleID, name: app.name))
    }
}

/// 앱 조건 한 줄: 아이콘, 이름, 조건(누르면 바뀜), 빼기
private struct TriggerRow: View {
    let trigger: AppTrigger
    let isActive: Bool
    let toggleMode: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 7) {
            AppIcon(bundleID: trigger.bundleID, size: 18)
            Text(verbatim: trigger.name)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .truncationMode(.tail)
                .layoutPriority(1)
            if isActive {
                Circle().fill(Color.orange).frame(width: 6, height: 6)
                    .help(L("지금 이 앱 때문에 잠들지 않습니다"))
            }
            Spacer(minLength: 4)
            Button(action: toggleMode) {
                // 자리가 모자라면(Small) 글 대신 아이콘
                ViewThatFits(in: .horizontal) {
                    modeLabel(Text(verbatim: modeTitle))
                    modeLabel(Image(systemName: trigger.frontmostOnly ? "macwindow" : "play.fill"))
                }
            }
            .buttonStyle(.plain)
            .help(modeTitle + " · " + L("누르면 실행 중일 때와 앞에 있을 때만을 바꿉니다"))
            Button(action: remove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(width: 18, height: 18)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help(L("빼기"))
            .accessibilityLabel(L("빼기"))
        }
        .padding(.horizontal, 7)
        .frame(height: 26)
        .background(isActive ? Color.orange.opacity(0.14) : Color.white.opacity(0.05),
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    private var modeTitle: String { trigger.frontmostOnly ? L("앞에 있을 때만") : L("실행 중일 때") }

    private func modeLabel(_ content: some View) -> some View {
        content
            .font(.system(size: 10, weight: .semibold))
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(.white.opacity(0.75))
            .padding(.horizontal, 7)
            .frame(height: 18)
            .background(Color.white.opacity(0.1), in: Capsule())
            .contentShape(Capsule())
    }
}

/// 배터리가 이만큼 남으면 끄기: − 값 + (0은 끄지 않음)
private struct BatteryFloorRow: View {
    @Binding var value: Int
    private let choices = [0, 5, 10, 15, 20, 30, 50]

    var body: some View {
        let index = choices.firstIndex(of: value) ?? choices.firstIndex { $0 > value } ?? 0
        HStack(spacing: 5) {
            Image(systemName: "battery.25percent")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
            Text(verbatim: L("배터리가 이만큼 남으면 끄기"))
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 4)
            stepButton("minus", L("줄이기"), enabled: index > 0) { value = choices[index - 1] }
            Text(verbatim: value > 0 ? "\(value)%" : L("끄지 않음"))
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .foregroundStyle(value > 0 ? .white : .white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(minWidth: 34)
            stepButton("plus", L("늘리기"), enabled: index < choices.count - 1) { value = choices[index + 1] }
        }
        .help(L("배터리로 쓰는 중 정한 값 이하로 내려가면 잠자기 방지를 끄고 노치에 알립니다."))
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
        .accessibilityLabel(help)
    }
}

/// 실행 중인 앱 목록에서 누르면 더한다
private struct AppPicker: View {
    let apps: [RunningApp]
    let pick: (RunningApp) -> Void

    var body: some View {
        if apps.isEmpty {
            Text(verbatim: L("더할 수 있는 실행 중인 앱이 없습니다"))
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.45))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 4)], spacing: 4) {
                    ForEach(apps) { app in
                        Button { pick(app) } label: {
                            HStack(spacing: 6) {
                                Image(nsImage: app.icon ?? NSImage()).resizable().frame(width: 16, height: 16)
                                Text(verbatim: app.name)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 6)
                            .frame(height: 24)
                            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(app.name)
                    }
                }
            }
            .scrollIndicators(.never)
            .frame(maxHeight: .infinity)
        }
    }
}

private struct RunningApp: Identifiable {
    let bundleID: String
    let name: String
    let icon: NSImage?
    var id: String { bundleID }
}
