import BatteryCore
import SwiftUI

/// 노치 안의 배터리 화면
/// 왼쪽: 잔량 고리와 상태 / 오른쪽: 자세한 값, 알림 기준(노치에서 바로 바꾼다), macOS 충전 한도
struct BatteryPanelView: View {
    let model: BatteryModel
    let openBatterySettings: () -> Void

    var body: some View {
        Group {
            if let status = model.status {
                HStack(alignment: .top, spacing: 12) {
                    levelRing(status)
                    GeometryReader { proxy in
                        // 높이가 모자라면(Small) 덜 중요한 값부터 뺀다
                        let rows = proxy.size.height >= 225 ? 4 : proxy.size.height >= 188 ? 3 : 2
                        VStack(alignment: .leading, spacing: 8) {
                            stats(status, rows: rows)
                            Spacer(minLength: 0)
                            alerts
                            limitRow
                        }
                    }
                }
            } else {
                Label(L("이 Mac에는 배터리가 없습니다"), systemImage: "powerplug")
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { model.panelAppeared() }
        .onDisappear { model.panelDisappeared() }
    }

    private func stats(_ status: BatteryStatus, rows: Int) -> some View {
        let all: [[(String, String, String)]] = [
            [("clock", L("남은 시간"), remaining(status)), ("powerplug", L("전원"), powerText(status))],
            [("thermometer.medium", L("온도"), status.temperature.map(model.settings.temperatureText) ?? "–"),
             ("heart", L("최대 용량"), healthText(status))],
            [("arrow.triangle.2.circlepath", L("충전 횟수"), status.cycleCount.map { cycles in
                status.designCycleCount.map { "\(cycles) / \($0)" } ?? "\(cycles)"
             } ?? "–"),
             ("battery.100percent", L("배터리"), batteryPowerText(status))],
            [("bolt", L("시스템 사용"), status.systemLoad.map { String(format: "%.1f W", $0) } ?? "–"),
             ("leaf", L("저전력 모드"), status.lowPowerMode ? L("켬") : L("끔"))],
        ]
        return Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
            ForEach(0..<rows, id: \.self) { row in
                GridRow {
                    ForEach(0..<2, id: \.self) { column in
                        let cell = all[row][column]
                        self.cell(cell.0, cell.1, cell.2)
                    }
                }
            }
        }
    }

    /// 충전 목표·배터리 부족 알림 기준
    private var alerts: some View {
        @Bindable var settings = model.settings
        return HStack(spacing: 8) {
            AlertStepper(title: L("충전 목표 알림"), symbol: "target", choices: [0, 70, 75, 80, 85, 90, 95, 100],
                         value: $settings.targetLevel)
            AlertStepper(title: L("배터리 부족 알림"), symbol: "battery.25percent", choices: [0, 10, 15, 20, 25, 30],
                         value: $settings.lowLevel)
        }
    }

    private var limitRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "battery.75percent")
                .foregroundStyle(.white.opacity(0.5))
            Text(verbatim: model.chargeLimit.map { L("macOS 충전 한도 \($0)%") } ?? L("macOS 충전 한도 없음 (\(100)%)"))
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Button(L("충전 한도 바꾸기…"), action: openBatterySettings)
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(Color.white.opacity(0.1), in: Capsule())
        }
        .frame(height: 22)
    }

    private func levelRing(_ status: BatteryStatus) -> some View {
        let tint = levelTint(status)
        return VStack(spacing: 8) {
            Spacer(minLength: 0)
            ZStack {
                Circle().stroke(Color.white.opacity(0.1), lineWidth: 8)
                if let limit = model.chargeLimit {
                    // 충전 한도 위치 표시
                    Circle()
                        .trim(from: Double(limit) / 100 - 0.004, to: Double(limit) / 100 + 0.004)
                        .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: 12))
                        .rotationEffect(.degrees(-90))
                }
                Circle()
                    .trim(from: 0, to: Double(status.level) / 100)
                    .stroke(tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    if status.isCharging {
                        Image(systemName: "bolt.fill").font(.system(size: 12)).foregroundStyle(tint)
                    }
                    Text(verbatim: "\(status.level)%")
                        .font(.system(size: 26, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.7)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 120, maxHeight: 120)
            Text(verbatim: stateText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(width: 124)
        .frame(maxHeight: .infinity)
    }

    private var stateText: String {
        switch model.chargeState {
        case .charging: L("충전 중")
        case .heldAtLimit(let limit): L("\(limit)%에서 충전 멈춤")
        case .full: L("완전히 충전됨")
        case .pluggedNotCharging: L("전원 연결됨 · 충전 안 함")
        case .onBattery: model.status?.lowPowerMode == true ? L("배터리 사용 중 · 저전력") : L("배터리 사용 중")
        case nil: ""
        }
    }

    private func levelTint(_ status: BatteryStatus) -> Color {
        if status.isCharging || status.isPluggedIn { return .green }
        if status.level <= 10 { return .red }
        if status.level <= 20 || status.lowPowerMode { return .yellow }
        return .white
    }

    private func remaining(_ status: BatteryStatus) -> String {
        if status.isCharging {
            return status.minutesToFull.map { L("\(BatteryText.duration(minutes: $0)) 후 충전 끝") } ?? L("계산 중")
        }
        if status.isPluggedIn { return "–" }
        return status.minutesToEmpty.map { BatteryText.duration(minutes: $0) } ?? L("계산 중")
    }

    private func powerText(_ status: BatteryStatus) -> String {
        guard status.isPluggedIn else { return L("배터리") }
        return status.adapterWatts.map { "\($0) W" } ?? L("연결됨")
    }

    private func batteryPowerText(_ status: BatteryStatus) -> String {
        guard let power = status.batteryPower else { return "0 W" }
        return power > 0 ? String(format: "+%.1f W", power) : String(format: "%.1f W", power)
    }

    private func healthText(_ status: BatteryStatus) -> String {
        if let health = model.systemHealth { return "\(health)%" }
        return status.estimatedHealth.map { "≈\($0)%" } ?? "–"
    }

    private func cell(_ symbol: String, _ title: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: 16)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title).font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.45))
                Text(verbatim: value).font(.system(size: 12, weight: .medium).monospacedDigit()).foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .frame(minWidth: 110, maxWidth: .infinity, alignment: .leading)
    }
}

/// 알림 기준: 이름, − 값 + (고를 수 있는 값을 차례로 옮겨 간다. 0은 끔)
private struct AlertStepper: View {
    let title: String
    let symbol: String
    let choices: [Int]
    @Binding var value: Int

    var body: some View {
        let index = choices.firstIndex(of: value) ?? choices.firstIndex { $0 > value } ?? 0
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            HStack(spacing: 4) {
                stepButton("minus", L("줄이기"), enabled: index > 0) { value = choices[index - 1] }
                Text(verbatim: value > 0 ? "\(value)%" : L("끔"))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(value > 0 ? .white : .white.opacity(0.5))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                stepButton("plus", L("늘리기"), enabled: index < choices.count - 1) { value = choices[index + 1] }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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
        .accessibilityLabel("\(title) \(help)")
    }
}
