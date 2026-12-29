import MagicNotchKit
import SwiftUI
import UniformTypeIdentifiers

/// 노치 모양: 위쪽 모서리는 바깥으로 휘고(메뉴 막대와 이어지게), 아래쪽은 둥글다.
/// topRadius가 0이면 다이내믹 아일랜드처럼 네 모서리가 모두 둥근 모양.
struct NotchShape: Shape {
    var topRadius: CGFloat
    var bottomRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topRadius, bottomRadius) }
        set {
            topRadius = newValue.first
            bottomRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        if topRadius <= 0.5 {
            return RoundedRectangle(cornerRadius: min(bottomRadius, rect.height / 2), style: .continuous).path(in: rect)
        }
        let t = topRadius
        let b = max(0, min(bottomRadius, rect.height - t, (rect.width - 2 * t) / 2))
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.minX + t, y: rect.minY + t),
                          control: CGPoint(x: rect.minX + t, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + t, y: rect.maxY - b))
        path.addQuadCurve(to: CGPoint(x: rect.minX + t + b, y: rect.maxY),
                          control: CGPoint(x: rect.minX + t, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - t - b, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - t, y: rect.maxY - b),
                          control: CGPoint(x: rect.maxX - t, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - t, y: rect.minY + t))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                          control: CGPoint(x: rect.maxX - t, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

/// 노치 창 전체 내용
struct NotchRootView: View {
    @Bindable var model: NotchViewModel

    var body: some View {
        let shape = NotchShape(topRadius: model.topRadius, bottomRadius: model.bottomRadius)
        let size = model.currentSize
        let expanded = model.state == .expanded

        ZStack(alignment: .top) {
            NotchBackground(model: model, shape: shape)
            content
                // 위쪽 휘는 모서리 폭만큼 안쪽에 배치
                .padding(.horizontal, model.topRadius)
            if expanded || model.expandedContentMounted {
                // 사라짐 효과(transition)를 쓰지 않는다: 접힌 뒤에도 남는 일이 있었다. 투명도·크기는 상태에 따라 정해진다.
                ExpandedNotchView(model: model)
                    .padding(.horizontal, model.topRadius)
                    .opacity(expanded ? 1 : 0)
                    .scaleEffect(expanded ? 1 : 0.94, anchor: .top)
                    .allowsHitTesting(expanded)
                    .accessibilityHidden(!expanded)
                    .transition(.identity)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(shape)
        .shadow(color: .black.opacity(expanded ? (isGlass ? 0.25 : 0.45) : 0), radius: 16, y: 8)
        // 옆 표시가 사라져 노치 크기로 돌아갈 때는 반동 없이 (노치보다 작아지지 않게)
        .animation(model.collapsedWing == 0 ? NotchWindowController.steadySpring : NotchWindowController.spring,
                   value: model.collapsedWing)
        .overlay {
            if model.isDropTargeted {
                shape.stroke(Color.accentColor.opacity(0.9), lineWidth: 2)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: dropTargetBinding) { providers in
            model.handleDrop(providers)
        }
        .padding(.top, model.geometry.topOffset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
        // 화면 글자가 한국어라 날짜·시간 표기도 한국어로 맞춘다
    }

    private var isGlass: Bool { model.services.settings.appearance == .glass }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .collapsed:
            Group {
                if let activity = model.pluginLiveActivity {
                    PluginActivityView(activity: activity, collapsedWidth: model.geometry.collapsedSize.width)
                        .transition(.opacity)
                } else if model.showsLiveActivity {
                    LiveActivityView(media: model.services.media, collapsedWidth: model.geometry.collapsedSize.width)
                        .transition(.opacity)
                } else {
                    Color.clear
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if let panelID = model.pluginLiveActivity?.panelID,
                   model.pluginPanels.contains(where: { $0.id == panelID }) {
                    model.requestPluginPanel(panelID)
                } else {
                    model.requestExpand(nil)
                }
            }
        case .peek:
            if let peek = model.peek {
                PeekView(peek: peek, collapsedWidth: model.geometry.collapsedSize.width)
                    .transition(.opacity)
                    .contentShape(Rectangle())
                    .onTapGesture { model.requestExpand(nil) }
            }
        case .expanded:
            EmptyView()  // 펼친 화면은 body에서 따로 붙인다
        }
    }

    private var dropTargetBinding: Binding<Bool> {
        Binding(
            get: { model.isDropTargeted },
            set: { targeted in
                model.isDropTargeted = targeted
                if targeted { model.requestExpand(.tray) }
            }
        )
    }
}

/// 노치 바탕: 검정 또는 리퀴드 글래스
struct NotchBackground: View {
    @Bindable var model: NotchViewModel
    let shape: NotchShape

    var body: some View {
        let appearance = model.services.settings.appearance
        // 유리는 펼쳤을 때만. 접힘·재생 중 표시·피크(복사됨 등 옆으로만 늘어나는 상태)는
        // 하드웨어 노치와 이어지도록 글래스 모드에서도 검정으로 둔다.
        if appearance == .black || model.state != .expanded {
            shape.fill(Color.black)
        } else {
            shape
                .fill(Color.black.opacity(0.18))
                .glassEffect(.regular.tint(Color.black.opacity(0.35)), in: shape)
        }
    }
}

/// 피크: 노치 왼쪽 날개에 아이콘, 오른쪽 날개에 짧은 글이나 막대
struct PeekView: View {
    let peek: NotchPeek
    let collapsedWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            Image(systemName: peek.symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(peek.tint)
                .contentTransition(.symbolEffect(.replace))
                .frame(maxWidth: .infinity)
            Color.clear.frame(width: collapsedWidth)
            Group {
                if let progress = peek.progress {
                    LevelBar(value: progress, tint: peek.tint)
                        .frame(height: 5)
                        .padding(.horizontal, 16)
                } else if let text = peek.text {
                    Text(text)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxHeight: .infinity)
    }
}

/// 플러그인 표시: 왼쪽 날개에 아이콘(진행 고리), 오른쪽 날개에 짧은 글이나 흐르는 시간
struct PluginActivityView: View {
    let activity: PluginLiveActivity
    let collapsedWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            icon.frame(maxWidth: .infinity)
            Color.clear.frame(width: collapsedWidth)
            label
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity)
        }
        .frame(maxHeight: .infinity)
    }

    @ViewBuilder
    private var icon: some View {
        let symbol = Image(systemName: activity.symbol)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(activity.tint)
        if let interval = activity.timerInterval, activity.countsDown {
            // 남은 시간 비율은 앱이 매초 계산한다
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let total = interval.upperBound.timeIntervalSince(interval.lowerBound)
                let left = interval.upperBound.timeIntervalSince(context.date)
                ProgressRing(value: total > 0 ? max(0, min(1, left / total)) : 0, tint: activity.tint) { symbol }
            }
        } else if let progress = activity.progress {
            ProgressRing(value: progress, tint: activity.tint) { symbol }
        } else {
            symbol
        }
    }

    @ViewBuilder
    private var label: some View {
        if let interval = activity.timerInterval {
            if activity.countsDown {
                Text(timerInterval: interval, countsDown: true)
            } else {
                Text(interval.lowerBound, style: .timer)
            }
        } else {
            Text(verbatim: activity.text)
        }
    }
}

/// 아이콘 둘레의 진행 고리
private struct ProgressRing<Label: View>: View {
    let value: Double
    let tint: Color
    @ViewBuilder let label: Label

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.16), lineWidth: 2)
            Circle()
                .trim(from: 0, to: max(0, min(1, value)))
                .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(-90))
            label.scaleEffect(0.8)
        }
        .frame(width: 20, height: 20)
    }
}

/// 볼륨·밝기 막대
struct LevelBar: View {
    let value: Double
    var tint: Color = .white

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.18))
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(1, value)) * proxy.size.width)
            }
        }
        .animation(.easeOut(duration: 0.12), value: value)
    }
}

/// 펼친 상태에서 HUD가 오면 위쪽 막대에 작게 표시
struct HeaderPeek: View {
    let peek: NotchPeek

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: peek.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(peek.tint)
                .contentTransition(.symbolEffect(.replace))
            if let progress = peek.progress {
                LevelBar(value: progress, tint: peek.tint).frame(width: 64, height: 4)
            } else if let text = peek.text {
                Text(text).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.1), in: Capsule())
    }
}

/// 펼친 노치: 위쪽 막대(탭) + 탭 내용
struct ExpandedNotchView: View {
    @Bindable var model: NotchViewModel

    var body: some View {
        VStack(spacing: 0) {
            NotchHeaderBar(model: model)
                .frame(height: model.geometry.headerHeight)
            Group {
                if let panel = model.activePluginPanel {
                    panel.content(model.pluginContext)
                        .id(panel.id)
                } else {
                    switch model.tab {
                    case .home: HomeView(model: model)
                    case .clipboard: ClipboardView(model: model)
                    case .tray: FileTrayView(model: model)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

struct NotchHeaderBar: View {
    @Bindable var model: NotchViewModel

    /// Small에서는 노치 왼쪽 자리가 좁아서 탭 이름을 빼고 아이콘만 보인다
    private var showsTabTitles: Bool { model.services.settings.sizePreset != .small }

    var body: some View {
        HStack(spacing: 6) {
            HStack(spacing: 2) {
                ForEach(NotchTab.allCases) { tab in
                    TabButton(tab: tab, isSelected: model.tab == tab && model.activePluginPanel == nil,
                              showsTitle: showsTabTitles) {
                        model.showTab(tab)
                        NotchEvents.didShow(tab)
                    }
                }
            }
            .padding(3)
            .glassEffect(.regular, in: Capsule())

            // 하드웨어 노치 자리는 비워 둔다
            Spacer(minLength: model.geometry.hasNotch ? model.geometry.collapsedSize.width + 8 : 8)

            if let peek = model.peek {
                // 잠깐 보이는 알림이 버튼 자리를 쓴다 (노치 자리를 넘지 않게)
                HeaderPeek(peek: peek).transition(.opacity)
            } else {
                HeaderEntriesView(model: model)
            }
            HeaderIconButton(symbol: model.keepOpen ? "pin.fill" : "pin", help: String(localized: "열어 두기")) {
                model.keepOpen.toggle()
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, model.geometry.hasNotch ? 0 : 6)
    }
}

/// 핀 왼쪽 버튼들: 플러그인 화면(메모 등)과 앱 바로 가기. 설정 → 모양에서 고른다.
/// 자리가 모자라면 마지막 자리에 ⋯ 메뉴를 두고 나머지를 넣는다.
private struct HeaderEntriesView: View {
    @Bindable var model: NotchViewModel

    var body: some View {
        let entries = model.headerEntries
        let capacity = HeaderEntry.capacity(for: model.geometry)
        let shown = entries.count > capacity ? Array(entries.prefix(capacity - 1)) : entries
        let overflow = entries.count > capacity ? Array(entries.dropFirst(capacity - 1)) : []
        ForEach(shown) { entry in
            button(entry)
                .contextMenu {
                    Button("위쪽 막대에서 빼기") { model.removeHeaderItem(entry.id) }
                    Button("위쪽 막대 설정…") { openHeaderSettings() }
                }
        }
        if !overflow.isEmpty {
            Menu {
                ForEach(overflow) { entry in
                    Button { perform(entry) } label: {
                        switch entry.kind {
                        case .plugin(let panel): Label(panel.title, systemImage: panel.symbol)
                        case .app(let url): Label { Text(verbatim: entry.title) } icon: { Image(nsImage: AppShortcut.icon(for: url)) }
                        }
                    }
                }
                Divider()
                Button("위쪽 막대 설정…") { openHeaderSettings() }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 26, height: 22)
                    .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(String(localized: "더 보기"))
        }
    }

    @ViewBuilder
    private func button(_ entry: HeaderEntry) -> some View {
        switch entry.kind {
        case .plugin(let panel):
            HeaderIconButton(symbol: panel.symbol, help: panel.title,
                             isSelected: model.activePluginPanel?.id == panel.id) {
                model.togglePluginPanel(panel.id)
            }
        case .app(let url):
            Button { perform(entry) } label: {
                Image(nsImage: AppShortcut.icon(for: url))
                    .resizable()
                    .frame(width: 18, height: 18)
                    .frame(width: 26, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(entry.title)
            .accessibilityLabel(entry.title)
        }
    }

    private func perform(_ entry: HeaderEntry) {
        switch entry.kind {
        case .plugin(let panel):
            model.togglePluginPanel(panel.id)
        case .app(let url):
            model.requestCollapse()
            AppShortcut.open(url)
        }
    }

    private func openHeaderSettings() {
        model.requestCollapse()
        SettingsWindowController.shared.show(services: model.services, paneID: SettingsPane.appearance.rawValue)
    }
}

private struct TabButton: View {
    let tab: NotchTab
    let isSelected: Bool
    /// 고른 탭에 이름을 함께 보일지 (Small에서는 아이콘만)
    var showsTitle = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: tab.symbol)
                if isSelected, showsTitle {
                    Text(tab.title).lineLimit(1)
                }
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.55))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(isSelected ? Color.white.opacity(0.16) : Color.clear, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(tab.title)
        .accessibilityLabel(tab.title)
    }
}

struct HeaderIconButton: View {
    let symbol: String
    let help: String
    /// 그 화면을 보여 주는 중 (플러그인 버튼)
    var isSelected = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSelected ? .white : .white.opacity(0.75))
                .frame(width: 26, height: 22)
                .background(isSelected ? Color.white.opacity(0.16) : Color.clear, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}
