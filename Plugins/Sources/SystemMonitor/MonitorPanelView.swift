import SwiftUI
import SystemMonitorCore

/// 노치 안의 시스템 모니터 화면
/// 위: 값과 그래프 (높이를 가득 쓴다. 핀을 누르면 그 값을 접힌 노치 옆에 보인다) / 아래: 디스크·메모리, CPU를 많이 쓰는 앱
struct MonitorPanelView: View {
    let model: MonitorModel

    var body: some View {
        @Bindable var settings = model.settings
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Tile(title: "CPU", symbol: "cpu", value: percent(model.cpu.last), detail: coresText,
                     history: model.cpu, maxValue: 1, tint: level(model.cpu.last ?? 0),
                     live: .cpu, liveMode: $settings.liveMode)
                Tile(title: "GPU", symbol: "square.stack.3d.up", value: model.hasGPU ? percent(model.gpu.last) : "–",
                     detail: nil, history: model.gpu, maxValue: 1, tint: .purple)
                Tile(title: L("메모리"), symbol: "memorychip", value: percent(model.memory.last),
                     detail: "\(MonitorMath.bytesText(model.memoryUsed)) / \(MonitorMath.bytesText(model.memoryTotal))",
                     history: model.memory, maxValue: 1, tint: pressureTint,
                     live: .memory, liveMode: $settings.liveMode)
                Tile(title: L("네트워크"), symbol: "arrow.up.arrow.down", value: "↓ " + MonitorMath.rateText(model.networkIn.last ?? 0),
                     detail: "↑ " + MonitorMath.rateText(model.networkOut.last ?? 0),
                     history: model.networkIn, maxValue: max(model.networkIn.maxValue, 50_000), tint: .blue,
                     live: .network, liveMode: $settings.liveMode)
            }
            .frame(minHeight: 80, maxHeight: .infinity)

            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    infoLine("internaldrive", L("디스크 여유 \(MonitorMath.bytesText(model.diskFree)) / \(MonitorMath.bytesText(model.diskTotal))"))
                    infoLine("arrow.down.doc", L("읽기 \(MonitorMath.rateText(model.diskReadRate)) · 쓰기 \(MonitorMath.rateText(model.diskWriteRate))"))
                    infoLine("arrow.left.arrow.right", L("스왑 \(MonitorMath.bytesText(model.swapUsed))"))
                    infoLine("gauge.with.dots.needle.33percent", pressureText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if model.settings.showProcesses {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: L("CPU를 많이 쓰는 앱"))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                        if model.processes.isEmpty {
                            Text(verbatim: L("재는 중…")).font(.system(size: 11)).foregroundStyle(.white.opacity(0.4))
                        }
                        ForEach(model.processes) { process in
                            HStack {
                                Text(verbatim: process.name).lineLimit(1).truncationMode(.middle)
                                Spacer(minLength: 6)
                                Text(verbatim: "\(Int((process.cpu * 100).rounded()))%").monospacedDigit()
                            }
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { model.panelAppeared() }
        .onDisappear { model.panelDisappeared() }
    }

    private var coresText: String? {
        guard !model.cores.isEmpty else { return nil }
        let busy = model.cores.filter { $0 > 0.5 }.count
        return L("코어 \(model.cores.count)개 · 바쁜 코어 \(busy)개")
    }

    private var pressureTint: Color {
        switch model.memoryPressure {
        case 4: .red
        case 2: .yellow
        default: .green
        }
    }

    private var pressureText: String {
        switch model.memoryPressure {
        case 4: L("메모리 압박 심각")
        case 2: L("메모리 압박 주의")
        default: L("메모리 압박 보통")
        }
    }

    private func percent(_ value: Double?) -> String {
        "\(Int(((value ?? 0) * 100).rounded()))%"
    }

    private func level(_ value: Double) -> Color {
        value > 0.8 ? .red : value > 0.5 ? .yellow : .green
    }

    private func infoLine(_ symbol: String, _ text: String) -> some View {
        Label {
            Text(verbatim: text).lineLimit(1).minimumScaleFactor(0.8)
        } icon: {
            Image(systemName: symbol).frame(width: 14)
        }
        .font(.system(size: 11))
        .foregroundStyle(.white.opacity(0.7))
    }
}

/// 값 하나와 최근 그래프
private struct Tile: View {
    let title: String
    let symbol: String
    let value: String
    let detail: String?
    let history: History
    let maxValue: Double
    let tint: Color
    /// 접힌 노치 옆에 보일 수 있는 값이면 그 종류와 지금 설정
    var live: MonitorLiveMode? = nil
    var liveMode: Binding<MonitorLiveMode>? = nil
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Label(title, systemImage: symbol)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .layoutPriority(1)
                Spacer(minLength: 0)
                if let live, let liveMode, hovering || liveMode.wrappedValue == live {
                    let pinned = liveMode.wrappedValue == live
                    Button { liveMode.wrappedValue = pinned ? .off : live } label: {
                        Image(systemName: pinned ? "pin.fill" : "pin")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(pinned ? tint : .white.opacity(0.35))
                            .frame(width: 14, height: 14)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(pinned ? L("접힌 노치 옆에서 빼기") : L("접힌 노치 옆에 보이기"))
                    .accessibilityLabel(pinned ? L("접힌 노치 옆에서 빼기") : L("접힌 노치 옆에 보이기"))
                }
            }
            Text(verbatim: value)
                .font(.system(size: 17, weight: .semibold).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(verbatim: detail ?? " ")
                .font(.system(size: 9.5))
                .foregroundStyle(.white.opacity(0.45))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Sparkline(values: history.values, maxValue: maxValue, tint: tint)
                .frame(maxHeight: .infinity)
        }
        .padding(9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { hovering = $0 }
    }
}

/// 최근 값 선 그래프 (오른쪽이 최신)
struct Sparkline: View {
    let values: [Double]
    let maxValue: Double
    let tint: Color
    var capacity = 60

    var body: some View {
        GeometryReader { proxy in
            let points = self.points(in: proxy.size)
            ZStack {
                if points.count > 1 {
                    Path { path in
                        path.move(to: CGPoint(x: points[0].x, y: proxy.size.height))
                        for point in points { path.addLine(to: point) }
                        path.addLine(to: CGPoint(x: points[points.count - 1].x, y: proxy.size.height))
                        path.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [tint.opacity(0.35), tint.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                    Path { path in
                        path.move(to: points[0])
                        for point in points.dropFirst() { path.addLine(to: point) }
                    }
                    .stroke(tint, style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
                }
            }
        }
    }

    private func points(in size: CGSize) -> [CGPoint] {
        guard maxValue > 0, !values.isEmpty else { return [] }
        let step = size.width / CGFloat(max(1, capacity - 1))
        let offset = CGFloat(capacity - values.count) * step
        return values.enumerated().map { index, value in
            CGPoint(x: offset + CGFloat(index) * step,
                    y: size.height - CGFloat(min(1, max(0, value / maxValue))) * (size.height - 1))
        }
    }
}
