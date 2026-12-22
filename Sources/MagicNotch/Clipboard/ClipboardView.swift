import MagicNotchCore
import SwiftUI

/// 클립보드 탭: 검색, 필터, 목록, 태그 편집
struct ClipboardView: View {
    @Bindable var model: NotchViewModel
    @FocusState private var searchFocused: Bool

    private var state: ClipboardPanelState { model.clipboardState }
    private var service: ClipboardService { model.services.clipboard }

    var body: some View {
        let results = service.results(query: state.query, filter: state.filter)

        VStack(spacing: 8) {
            HStack(spacing: 8) {
                // 안내 문구는 언어마다 길이가 달라, 칸에 들어가는 가장 긴 것을 보여 준다
                SearchField(text: Bindable(state).query, focused: $searchFocused,
                            placeholders: [String(localized: "검색 (글자, 앱, #태그, 이미지 속 글자)"),
                                           String(localized: "검색 (글자, 앱, #태그)"),
                                           String(localized: "검색")])
                    .frame(width: model.geometry.expandedSize.width < 600 ? 180 : 210)
                FilterChips(state: state, tags: service.search.allTags)
            }

            if let notice = service.notice {
                NoticeBanner(text: notice) { service.dismissNotice() }
            }

            if results.isEmpty {
                EmptyResults(isSearching: !state.query.isEmpty || state.filter != .all)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, item in
                                ClipboardRow(item: item, index: index, isSelected: index == state.selectedIndex, model: model)
                                    .id(item.id)
                                    .onTapGesture { model.choose(item) }
                                    .onHover { hovering in
                                        if hovering { state.selectedIndex = index }
                                    }
                                    .contextMenu { RowMenu(item: item, model: model) }
                            }
                        }
                    }
                    .scrollIndicators(.never)
                    .onChange(of: state.selectedIndex) { _, index in
                        guard results.indices.contains(index) else { return }
                        proxy.scrollTo(results[index].id)
                    }
                }
            }

            Footer(count: results.count, total: service.items.count)
        }
        .overlay {
            if let id = state.editingTagsFor, let item = service.items.first(where: { $0.id == id }) {
                ZStack {
                    // 뒤 목록을 가려서 편집 카드만 눈에 띄게
                    Color.black.opacity(0.7)
                        .padding(-20)
                        .onTapGesture { state.editingTagsFor = nil }
                    TagEditor(item: item, model: model)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: state.editingTagsFor)
        .onChange(of: state.query) { state.selectedIndex = 0 }
        .onChange(of: state.filter) { state.selectedIndex = 0 }
        .onChange(of: state.focusRequest) { searchFocused = true }
        .onAppear {
            if model.openedByKeyboard { searchFocused = true }
        }
    }
}

// MARK: - 줄

struct ClipboardRow: View {
    let item: ClipboardItem
    let index: Int?
    let isSelected: Bool
    @Bindable var model: NotchViewModel
    var compact = false

    private var service: ClipboardService { model.services.clipboard }

    var body: some View {
        HStack(spacing: 10) {
            leadingIcon
                .frame(width: compact ? 22 : 30, height: compact ? 22 : 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title.isEmpty ? " " : item.title)
                    .font(.system(size: compact ? 12 : 12.5))
                    .foregroundStyle(.white)
                    .lineLimit(compact ? 1 : 2)
                if !compact {
                    subtitle
                }
            }
            Spacer(minLength: 4)

            if item.isPinned {
                Image(systemName: "pin.fill").font(.system(size: 9)).foregroundStyle(.orange)
            }
            if item.isFavorite {
                Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(.yellow)
            }
            if let index, index < 9, !compact {
                Text(verbatim: "⌘\(index + 1)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(isSelected ? 0.6 : 0.25))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, compact ? 4 : 6)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isSelected ? Color.white.opacity(0.13) : Color.white.opacity(compact ? 0.05 : 0))
        )
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var leadingIcon: some View {
        switch item.kind {
        case .image:
            if let image = service.thumbnail(for: item) {
                // 주어진 정사각형을 채우고 넘치는 부분은 잘라낸다
                Color.clear
                    .overlay {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            } else {
                symbol("photo")
            }
        case .file:
            if let url = item.fileURLs.first {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable()
            } else {
                symbol("doc")
            }
        case .text, .richText:
            if let icon = AppIconCache.icon(forBundleID: item.sourceBundleID) {
                Image(nsImage: icon).resizable()
            } else {
                symbol(item.kind == .richText ? "textformat" : "text.alignleft")
            }
        }
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 13))
            .foregroundStyle(.white.opacity(0.6))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private var subtitle: some View {
        HStack(spacing: 5) {
            if let app = item.sourceAppName {
                Text(app)
            }
            Text(item.lastUsedAt, format: .relative(presentation: .named))
            if item.kind == .richText {
                Text("서식")
            }
            if service.recognizedText[item.id] != nil {
                Label("글자 인식됨", systemImage: "text.viewfinder").labelStyle(.titleAndIcon)
            }
            ForEach(service.tags[item.id] ?? [], id: \.self) { tag in
                Text("#\(tag)").foregroundStyle(Color.accentColor.opacity(0.9))
            }
        }
        .font(.system(size: 10))
        .foregroundStyle(.white.opacity(0.45))
        .lineLimit(1)
    }
}

private struct RowMenu: View {
    let item: ClipboardItem
    @Bindable var model: NotchViewModel

    var body: some View {
        let service = model.services.clipboard
        Button("붙여넣기") { model.choose(item) }
        if item.kind == .richText {
            Button("서식 없이 붙여넣기") { model.choose(item, plainTextOnly: true) }
        }
        Button("복사만 하기") { service.use(item, paste: false) }
        Divider()
        // "고정"·"즐겨찾기"는 필터 칩 이름과 같은 글자라, 다른 언어에서 동작 이름(Pin 등)으로 갈리도록 키를 따로 둔다
        Button(item.isPinned ? String(localized: "고정 해제") : String(localized: "menu.pin", defaultValue: "고정")) { service.togglePin(item.id) }
        Button(item.isFavorite ? String(localized: "즐겨찾기 해제") : String(localized: "menu.favorite", defaultValue: "즐겨찾기")) { service.toggleFavorite(item.id) }
        Button("태그 편집…") { model.clipboardState.editingTagsFor = item.id }
        if let ocr = service.recognizedText[item.id] {
            Button("인식한 글자 복사") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(ocr, forType: .string)
            }
        }
        if item.kind == .file, let url = item.fileURLs.first {
            Button("Finder에서 보기") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        }
        Divider()
        Button("삭제", role: .destructive) { service.delete(item.id) }
    }
}

// MARK: - 위쪽 컨트롤

private struct SearchField: View {
    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    var placeholders: [String]   // 긴 것부터

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
            TextField("", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .focused(focused)
                .overlay(alignment: .leading) {
                    if text.isEmpty {
                        ViewThatFits(in: .horizontal) {
                            ForEach(placeholders, id: \.self) { Text($0).lineLimit(1) }
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.4))
                        .allowsHitTesting(false)
                    }
                }
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.white.opacity(0.4))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.09), in: Capsule())
    }
}

private struct FilterChips: View {
    @Bindable var state: ClipboardPanelState
    let tags: [String]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 4) {
                chip(Text("전체"), .all)
                chip(Text("고정"), .pinned, symbol: "pin.fill")
                chip(Text("즐겨찾기"), .favorites, symbol: "star.fill")
                chip(Text("이미지"), .kind(.image), symbol: "photo")
                chip(Text("파일"), .kind(.file), symbol: "doc")
                ForEach(tags, id: \.self) { tag in
                    chip(Text(verbatim: "#\(tag)"), .tag(tag))
                }
            }
        }
        .scrollIndicators(.never)
    }

    private func chip(_ title: Text, _ filter: ClipboardFilter, symbol: String? = nil) -> some View {
        let selected = state.filter == filter
        return Button {
            state.filter = selected && filter != .all ? .all : filter
        } label: {
            HStack(spacing: 3) {
                if let symbol { Image(systemName: symbol).font(.system(size: 8)) }
                title
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(selected ? Color.black : Color.white.opacity(0.7))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(selected ? Color.white : Color.white.opacity(0.08), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct NoticeBanner: View {
    let text: String
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.trianglebadge.exclamationmark.fill").foregroundStyle(.orange)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action: dismiss) { Image(systemName: "xmark") }.buttonStyle(.plain)
        }
        .font(.system(size: 11))
        .foregroundStyle(.white.opacity(0.85))
        .padding(8)
        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct EmptyResults: View {
    let isSearching: Bool

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: isSearching ? "magnifyingglass" : "doc.on.clipboard")
                .font(.system(size: 22))
            Text(isSearching ? "일치하는 항목이 없습니다" : "복사한 내용이 여기에 쌓입니다")
                .font(.system(size: 12))
        }
        .foregroundStyle(.white.opacity(0.4))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct Footer: View {
    let count: Int
    let total: Int

    var body: some View {
        HStack {
            Text("↩ 붙여넣기 · ⇧↩ 서식 없이 · ⌘1–9 빠른 붙여넣기 · esc 닫기")
            Spacer()
            Text(count == total ? "\(total)개" : "\(count) / \(total)개")
        }
        .font(.system(size: 10))
        .foregroundStyle(.white.opacity(0.35))
    }
}

// MARK: - 태그 편집

private struct TagEditor: View {
    let item: ClipboardItem
    @Bindable var model: NotchViewModel
    @State private var text = ""
    @FocusState private var focused: Bool

    private var service: ClipboardService { model.services.clipboard }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("태그 편집").font(.system(size: 13, weight: .semibold))
            Text(item.title)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
            TextField("쉼표나 공백으로 구분 (예: 업무, 주소)", text: $text)
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .onSubmit(save)
            let suggestions = service.search.allTags.filter { !parseTags(text).contains($0) }
            if !suggestions.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 4) {
                        ForEach(suggestions.prefix(12), id: \.self) { tag in
                            Button("#\(tag)") {
                                text = (parseTags(text) + [tag]).joined(separator: ", ")
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.white.opacity(0.1), in: Capsule())
                        }
                    }
                }
                .scrollIndicators(.never)
            }
            HStack {
                Spacer()
                Button("취소") { model.clipboardState.editingTagsFor = nil }
                    .keyboardShortcut(.cancelAction)
                Button("저장", action: save)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
        .frame(width: 360)
        .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.12)))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
        .onAppear {
            text = (service.tags[item.id] ?? []).joined(separator: ", ")
            focused = true
        }
    }

    private func save() {
        service.setTags(parseTags(text), for: item.id)
        model.clipboardState.editingTagsFor = nil
    }
}
