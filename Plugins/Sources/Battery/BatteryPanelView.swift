import BatteryCore
import SwiftUI

/// 노치 안의 배터리 화면
struct BatteryPanelView: View {
    let model: BatteryModel
    let openBatterySettings: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            if let status = model.status {
                levelRing(status)
                VStack(alignment: .leading, spacing: 8) {
                    Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 7) {
                        GridRow {
                            cell("clock", L("남은 시간"), remaining(status))
                            cell("powerplug", L("전원"), powerText(status))
                        }
                        GridRow {
                            cell("bolt", L("시스템 사용"), status.systemLoad.map { String(format: "%.1f W", $0) } ?? "–")
                            cell("battery.100percent", L("배터리"), batteryPowerText(status))
                        }
                        GridRow {
                            cell("thermometer.medium", L("온도"), status.temperature.map(model.settings.temperatureText) ?? "–")
                            cell("heart", L("최대 용량"), healthText(status))
                        }
                        GridRow {
                            cell("arrow.triangle.2.circlepath", L("충전 횟수"), status.cycleCount.map { cycles in
                                status.designCycleCount.map { "\(cycles) / \($0)" } ?? "\(cycles)"
                            } ?? "–")
                            cell("target", L("충전 알림"), model.settings.targetLevel > 0 ? "\(model.settings.targetLevel)%" : L("끔"))
                        }
                    }
                    Divider().overlay(Color.white.opacity(0.1))
                    HStack(spacing: 6) {
                        Image(systemName: "battery.75percent")
                            .foregroundStyle(.white.opacity(0.5))
                        Text(verbatim: model.chargeLimit.map { L("macOS 충전 한도 \($0)%") } ?? L("macOS 충전 한도 없음 (\(100)%)"))
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                        Button(L("충전 한도 바꾸기…"), action: openBatterySettings)
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Color.white.opacity(0.1), in: Capsule())
                    }
                }
            } else {
                Label(L("이 Mac에는 배터리가 없습니다"), systemImage: "powerplug")
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { model.panelAppeared() }
        .onDisappear { model.panelDisappeared() }
    }

    private func levelRing(_ status: BatteryStatus) -> some View {
        let tint = levelTint(status)
        return VStack(spacing: 6) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.1), lineWidth: 7)
                if let limit = model.chargeLimit {
                    // 충전 한도 위치 표시
                    Circle()
                        .trim(from: Double(limit) / 100 - 0.004, to: Double(limit) / 100 + 0.004)
                        .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: 11))
                        .rotationEffect(.degrees(-90))
                }
                Circle()
                    .trim(from: 0, to: Double(status.level) / 100)
                    .stroke(tint, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    if status.isCharging {
                        Image(systemName: "bolt.fill").font(.system(size: 11)).foregroundStyle(tint)
                    }
                    Text(verbatim: "\(status.level)%")
                        .font(.system(size: 22, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white)
                }
            }
            .frame(width: 92, height: 92)
            Text(verbatim: stateText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .frame(width: 110)
                .lineLimit(2)
        }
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
        .frame(minWidth: 120, alignment: .leading)
    }
}
