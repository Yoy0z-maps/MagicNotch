import AppKit
import MagicNotchCore
import SwiftUI

/// 플러그인 스토어 창 (Raycast 스토어 방식): 왼쪽에서 찾아 고르고, 오른쪽에서 소개·스크린샷을 보고 설치한다
@MainActor
final class PluginStoreWindowController {
    static let shared = PluginStoreWindowController()
    private var window: NSWindow?
    let model = PluginStoreModel()

    /// - Parameter pluginID: 열 때 고를 플러그인
    func show(services: AppServices, pluginID: String? = nil) {
        if let pluginID {
            model.filter = .all
            model.query = ""
            model.selection = pluginID
        }
        if window == nil {
            let hosting = NSHostingController(rootView: PluginStoreView(services: services, model: model))
            hosting.sizingOptions = [.minSize]
            let window = NSWindow(contentViewController: hosting)
            window.title = String(localized: "플러그인 스토어")
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.toolbarStyle = .unified
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 960, height: 640))
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

@MainActor
@Observable
final class PluginStoreModel {
    enum Filter: String, CaseIterable, Identifiable {
        case all, installed, updates
        var id: String { rawValue }
        var title: String {
            switch self {
            case .all: String(localized: "전체")
            case .installed: String(localized: "설치됨")
            case .updates: String(localized: "업데이트")
            }
        }
    }

    var query = ""
    var filter: Filter = .all
    var selection: String?
}

/// 스토어 목록의 한 줄: 목록(catalog)에 있는 것과, 목록에 없지만 설치된 것(개발 중인 플러그인 등)
@MainActor
struct StoreItem: Identifiable {
    let id: String
    let entry: PluginCatalog.Entry?
    let installed: InstalledPlugin?

    func name(_ languages: [String]) -> String {
        if let entry { return entry.localizedName(preferred: languages) }
        return installed?.info.name ?? id
    }

    func summary(_ languages: [String]) -> String {
        if let entry { return entry.localizedSummary(preferred: languages) }
        return installed?.info.summary ?? ""
    }

    var symbol: String {
        if let entry { return entry.symbol }
        return installed?.info.symbol ?? "puzzlepiece.extension"
    }
}

struct PluginStoreView: View {
    let services: AppServices
    @Bindable var model: PluginStoreModel
    private var plugins: PluginManager { services.plugins }
    private var languages: [String] { Bundle.main.preferredLocalizations }

    private var allItems: [StoreItem] {
        var items = plugins.catalog.map { entry in
            StoreItem(id: entry.id, entry: entry, installed: plugins.installed.first { $0.id == entry.id })
        }
        for plugin in plugins.installed where !items.contains(where: { $0.id == plugin.id }) {
            items.append(StoreItem(id: plugin.id, entry: nil, installed: plugin))
        }
        return items
    }

    private var items: [StoreItem] {
        allItems.filter { item in
            switch model.filter {
            case .all: break
            case .installed: guard item.installed != nil else { return false }
            case .updates: guard let installed = item.installed, plugins.availableUpdate(for: installed) != nil else { return false }
            }
            guard !model.query.isEmpty else { return true }
            if let entry = item.entry { return entry.matches(model.query) }
            let text = [item.id, item.installed?.info.name ?? "", item.installed?.info.summary ?? ""].joined(separator: " ")
            return text.localizedStandardContains(model.query)
        }
    }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 260, ideal: 290, max: 360)
        } detail: {
            detail
        }
        .frame(minWidth: 820, minHeight: 540)
        .task {
            if plugins.catalogState != .loaded { await plugins.refreshCatalog() }
            selectFirstIfNeeded()
        }
        .onChange(of: model.query) { selectFirstIfNeeded() }
        .onChange(of: model.filter) { selectFirstIfNeeded() }
        .onChange(of: plugins.catalog.count) { selectFirstIfNeeded() }
    }

    private func selectFirstIfNeeded() {
        let visible = items
        if model.selection == nil || !visible.contains(where: { $0.id == model.selection }) {
            model.selection = visible.first?.id
        }
    }

    // MARK: 왼쪽 목록

    private var sidebar: some View {
        VStack(spacing: 0) {
            Picker("", selection: $model.filter) {
                ForEach(PluginStoreModel.Filter.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            List(selection: $model.selection) {
                ForEach(items) { item in
                    StoreRow(item: item, languages: languages,
                             hasUpdate: item.installed.flatMap(plugins.availableUpdate(for:)) != nil)
                        .tag(item.id)
                }
            }
            .listStyle(.sidebar)
            .overlay {
                if items.isEmpty { emptyList }
            }
        }
        .searchable(text: $model.query, placement: .sidebar, prompt: Text("플러그인 검색"))
        .toolbar {
            ToolbarItem {
                Button {
                    Task { await plugins.refreshCatalog() }
                } label: {
                    Label("목록 새로 고침", systemImage: "arrow.clockwise")
                }
                .disabled(plugins.catalogState == .loading)
                .help(Text("목록 새로 고침"))
            }
        }
    }

    @ViewBuilder private var emptyList: some View {
        switch plugins.catalogState {
        case .loading where plugins.catalog.isEmpty:
            ProgressView()
        case .failed(let message) where plugins.catalog.isEmpty:
            ContentUnavailableView {
                Label("목록을 불러오지 못했습니다", systemImage: "wifi.exclamationmark")
            } description: {
                Text(verbatim: message)
            } actions: {
                Button("다시 시도") { Task { await plugins.refreshCatalog() } }
            }
        default:
            if !model.query.isEmpty {
                ContentUnavailableView.search(text: model.query)
            } else {
                ContentUnavailableView("플러그인이 없습니다", systemImage: "puzzlepiece.extension")
            }
        }
    }

    // MARK: 오른쪽 소개

    @ViewBuilder private var detail: some View {
        if let id = model.selection, let item = allItems.first(where: { $0.id == id }) {
            PluginDetailView(item: item, services: services, languages: languages)
                .id(item.id)
        } else {
            ContentUnavailableView("플러그인을 고르세요", systemImage: "puzzlepiece.extension",
                                   description: Text("왼쪽에서 플러그인을 고르면 소개와 스크린샷을 볼 수 있습니다."))
        }
    }
}

private struct StoreRow: View {
    let item: StoreItem
    let languages: [String]
    let hasUpdate: Bool

    var body: some View {
        HStack(spacing: 10) {
            StorePluginIcon(symbol: item.symbol, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.name(languages)).font(.body.weight(.semibold)).lineLimit(1)
                Text(verbatim: item.summary(languages))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            if hasUpdate {
                Image(systemName: "arrow.down.circle.fill").foregroundStyle(.blue).help(Text("업데이트"))
            } else if item.installed != nil {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).help(Text("설치됨"))
            }
        }
        .padding(.vertical, 3)
    }
}

struct StorePluginIcon: View {
    let symbol: String
    var size: CGFloat = 32

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [Color(red: 0.42, green: 0.36, blue: 0.95), Color(red: 0.62, green: 0.30, blue: 0.86)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            )
            .shadow(color: .black.opacity(0.15), radius: size * 0.06, y: size * 0.03)
    }
}

/// 플러그인 소개 페이지
struct PluginDetailView: View {
    let item: StoreItem
    let services: AppServices
    let languages: [String]
    @State private var confirmRemoval = false
    private var plugins: PluginManager { services.plugins }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                if let installed = item.installed, installed.state == .needsRestart {
                    restartBanner
                }
                if let error = plugins.installErrors[item.id] {
                    Label { Text(verbatim: error) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .foregroundStyle(.red)
                }
                if let shots = item.entry?.screenshots, !shots.isEmpty {
                    ScreenshotGallery(shots: shots, languages: languages)
                }
                if let text = item.entry?.localizedDescription(preferred: languages) {
                    StoreMarkdown(text: text)
                } else if let summary = item.installed?.info.summary {
                    Text(verbatim: summary)
                }
                infoGrid
            }
            .padding(28)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .confirmationDialog(
            Text("\(item.name(languages)) 플러그인을 제거할까요?"),
            isPresented: $confirmRemoval
        ) {
            Button("제거", role: .destructive) {
                if let installed = item.installed { plugins.uninstall(installed) }
            }
        } message: {
            Text("플러그인 설정은 남아 있어서 다시 설치하면 그대로 쓸 수 있습니다.")
        }
    }

    // MARK: 머리

    private var header: some View {
        HStack(alignment: .top, spacing: 18) {
            StorePluginIcon(symbol: item.symbol, size: 76)
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: item.name(languages)).font(.largeTitle.weight(.bold))
                HStack(spacing: 6) {
                    Text(verbatim: item.entry?.author ?? "Magic Notch")
                    Text(verbatim: "·")
                    Text(verbatim: item.entry?.version ?? item.installed?.info.version ?? "")
                    ForEach(item.entry?.categories ?? [], id: \.self) { category in
                        Text(verbatim: storeCategoryTitle(category))
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.15), in: Capsule())
                    }
                }
                .font(.callout)
                .foregroundStyle(.secondary)
                Text(verbatim: item.summary(languages))
                    .font(.title3)
                    .foregroundStyle(.primary.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
                actions.padding(.top, 8)
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder private var actions: some View {
        HStack(spacing: 10) {
            if plugins.busy.contains(item.id) {
                ProgressView().controlSize(.small)
                Text("설치하는 중…").foregroundStyle(.secondary)
            } else if let installed = item.installed {
                if let update = plugins.availableUpdate(for: installed) {
                    Button("\(update.version)(으)로 업데이트") { Task { await plugins.install(update, askForPermissions: true) } }
                        .buttonStyle(.borderedProminent)
                }
                Toggle(isOn: Binding(
                    get: { installed.state == .running || installed.state == .needsRestart },
                    set: { plugins.setEnabled(installed, $0) }
                )) {
                    Text("켜기")
                }
                .toggleStyle(.switch)
                .disabled(plugins.safeMode)
                if let pane = installed.instance?.settingsPanes.first, installed.isRunning {
                    Button("설정 열기") { SettingsWindowController.shared.show(services: services, paneID: pane.id) }
                }
                Button("제거", role: .destructive) { confirmRemoval = true }
            } else if let entry = item.entry {
                // 목록에는 이 앱 버전과 맞는 플러그인만 들어 있다
                Button {
                    Task { await plugins.install(entry, askForPermissions: true) }
                } label: {
                    Label("확장 프로그램 설치", systemImage: "arrow.down.circle.fill")
                        .padding(.horizontal, 6)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(plugins.safeMode)
            }
        }
    }

    private var restartBanner: some View {
        HStack {
            Label("다시 시작하면 새 버전이 적용됩니다", systemImage: "arrow.clockwise.circle.fill")
                .foregroundStyle(.blue)
            Spacer()
            Button("지금 다시 시작") { plugins.relaunch() }
        }
        .padding(12)
        .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: 정보

    private var infoGrid: some View {
        let entry = item.entry
        let permissions = entry?.permissions ?? item.installed?.info.permissions ?? []
        return VStack(alignment: .leading, spacing: 10) {
            Text("정보").font(.headline)
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 18, verticalSpacing: 8) {
                infoRow("버전", entry?.version ?? item.installed?.info.version ?? "")
                if let installed = item.installed, let entry, installed.info.version != entry.version {
                    infoRow("설치된 버전", installed.info.version)
                }
                if let length = entry?.length {
                    infoRow("크기", ByteCountFormatter.string(fromByteCount: Int64(length), countStyle: .file))
                }
                infoRow("필요한 권한", permissions.isEmpty
                        ? String(localized: "없음")
                        : permissions.map(pluginPermissionTitle).formatted(.list(type: .and)))
                if let extensions = entry?.fileExtensions, !extensions.isEmpty {
                    infoRow("여는 파일", extensions.map { "." + $0 }.joined(separator: " "))
                }
                if let minimum = entry?.minimumAppVersion ?? item.installed?.info.minimumAppVersion {
                    infoRow("필요한 앱 버전", "Magic Notch \(minimum)+")
                }
                if let homepage = entry?.homepage {
                    GridRow {
                        Text("웹사이트").foregroundStyle(.secondary)
                        Link(destination: homepage) { Text(verbatim: homepage.host() ?? homepage.absoluteString) }
                    }
                }
            }
            .font(.callout)
        }
    }

    private func infoRow(_ title: LocalizedStringKey, _ value: String) -> some View {
        GridRow {
            Text(title).foregroundStyle(.secondary)
            Text(verbatim: value).textSelection(.enabled)
        }
    }
}

func storeCategoryTitle(_ id: String) -> String {
    switch id {
    case "productivity": String(localized: "생산성")
    case "files": String(localized: "파일")
    case "capture": String(localized: "캡처")
    case "windows": String(localized: "창 관리")
    case "menubar": String(localized: "메뉴 막대")
    case "fun": String(localized: "재미")
    case "system": String(localized: "시스템")
    default: id
    }
}

// MARK: 스크린샷

private struct ScreenshotGallery: View {
    let shots: [PluginCatalog.Entry.Screenshot]
    let languages: [String]
    @State private var index = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                StoreImage(url: shots[index].url)
                    .aspectRatio(16.0 / 10.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.primary.opacity(0.1)))
                if shots.count > 1 {
                    HStack {
                        arrow("chevron.left") { index = (index - 1 + shots.count) % shots.count }
                        Spacer()
                        arrow("chevron.right") { index = (index + 1) % shots.count }
                    }
                    .padding(10)
                }
            }
            if let caption = shots[index].localizedCaption(preferred: languages) {
                Text(verbatim: caption).font(.callout).foregroundStyle(.secondary)
            }
            if shots.count > 1 {
                HStack(spacing: 8) {
                    ForEach(shots.indices, id: \.self) { i in
                        StoreImage(url: shots[i].url)
                            .aspectRatio(16.0 / 10.0, contentMode: .fit)
                            .frame(width: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(i == index ? Color.accentColor : Color.primary.opacity(0.1), lineWidth: i == index ? 2 : 1)
                            )
                            .opacity(i == index ? 1 : 0.7)
                            .onTapGesture { index = i }
                    }
                }
            }
        }
    }

    private func arrow(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(.black.opacity(0.45), in: Circle())
        }
        .buttonStyle(.plain)
    }
}

/// 스토어 그림 (내려받은 것을 기억해 둔다)
private struct StoreImage: View {
    let url: URL
    @State private var image: NSImage?

    init(url: URL) {
        self.url = url
        _image = State(initialValue: StoreImageCache.shared.cached(url))
    }

    var body: some View {
        ZStack {
            Rectangle().fill(Color.secondary.opacity(0.08))
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .task(id: url) {
            if image == nil { image = await StoreImageCache.shared.load(url) }
        }
    }
}

@MainActor
final class StoreImageCache {
    static let shared = StoreImageCache()
    private let cache = NSCache<NSURL, NSImage>()

    func cached(_ url: URL) -> NSImage? {
        if let image = cache.object(forKey: url as NSURL) { return image }
        // 파일은 바로 읽는다 (개발용 목록·스냅샷)
        if url.isFileURL, let image = NSImage(contentsOf: url) {
            cache.setObject(image, forKey: url as NSURL)
            return image
        }
        return nil
    }

    func load(_ url: URL) async -> NSImage? {
        if let image = cached(url) { return image }
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode ?? 200 == 200,
              let image = NSImage(data: data) else { return nil }
        cache.setObject(image, forKey: url as NSURL)
        return image
    }
}

// MARK: 소개 글 (간단한 마크다운)

struct StoreMarkdown: View {
    let text: String

    private enum Block: Hashable {
        case heading(String), bullet(String), paragraph(String)
    }

    private var blocks: [Block] {
        var result: [Block] = []
        var paragraph: [String] = []
        func flush() {
            if !paragraph.isEmpty { result.append(.paragraph(paragraph.joined(separator: " "))) }
            paragraph = []
        }
        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                flush()
            } else if line.hasPrefix("#") {
                flush()
                result.append(.heading(line.drop { $0 == "#" }.trimmingCharacters(in: .whitespaces)))
            } else if line.hasPrefix("- ") || line.hasPrefix("• ") {
                flush()
                result.append(.bullet(String(line.dropFirst(2))))
            } else {
                paragraph.append(line)
            }
        }
        flush()
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .heading(let text):
                    Text(inline(text)).font(.title3.weight(.semibold)).padding(.top, 6)
                case .bullet(let text):
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: "•").foregroundStyle(.secondary)
                        Text(inline(text)).fixedSize(horizontal: false, vertical: true)
                    }
                case .paragraph(let text):
                    Text(inline(text)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .font(.body)
        .lineSpacing(2)
        .textSelection(.enabled)
    }

    private func inline(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }
}
