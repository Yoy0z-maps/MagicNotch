import AppKit
import MagicNotchKit
import MemoCore
import Observation
import SwiftUI

/// 노치 메모 화면의 상태. 노치를 접었다 펴도 쓰던 글이 남도록 플러그인이 갖고 있는다.
@MainActor
@Observable
final class MemoPanelModel {
    let store: MemoStore
    let settings: MemoSettings
    var draft = ""
    var editingID: UUID?
    var editText = ""
    /// 방금 복사한 메모 (잠깐 체크 표시)
    var copiedID: UUID?
    let dictation = MemoDictation()
    /// 지금 메모 단축키 ("⌃⌥N"). 끄면 nil
    var shortcutText: String?

    init(store: MemoStore, settings: MemoSettings) {
        self.store = store
        self.settings = settings
        dictation.onText = { [weak self] text in
            guard let self else { return }
            draft = MemoText.appending(text, to: draft)
        }
    }

    /// 글을 쓰거나 받아쓰는 중이면 마우스가 노치 밖으로 나가도 접지 않는다
    var isWriting: Bool { !draft.isEmpty || editingID != nil || dictation.isActive }

    func toggleDictation() {
        dictation.toggle(localeID: settings.dictationLocale)
    }

    func save(context: PluginNotchContext) {
        // 받아쓰는 중이면 아직 확정되지 않은 글까지 함께 저장한다
        var text = draft
        if dictation.isActive {
            text = MemoText.appending(dictation.partial, to: text)
            dictation.cancel()
        }
        guard store.add(text) != nil else { return }
        draft = ""
        PluginEvent.post("memo.added")
        if settings.closeAfterSaving { context.collapse() }
    }

    func beginEdit(_ memo: Memo) {
        editText = memo.text
        editingID = memo.id
    }

    func commitEdit() {
        if let editingID { store.update(editingID, text: editText) }
        editingID = nil
    }

    func cancelEdit() {
        editingID = nil
    }

    func copy(_ memo: Memo) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(memo.text, forType: .string)
        copiedID = memo.id
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            if self?.copiedID == memo.id { self?.copiedID = nil }
        }
    }

    func delete(_ memo: Memo) {
        if editingID == memo.id { editingID = nil }
        store.delete(memo.id)
        // 되돌리기는 잠깐만 보인다
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(5))
            if self?.store.lastDeleted?.memo.id == memo.id { self?.store.clearUndo() }
        }
    }
}

struct MemoPanelView: View {
    @Bindable var model: MemoPanelModel
    let context: PluginNotchContext
    @FocusState private var inputFocused: Bool
    @FocusState private var editFocused: Bool

    var body: some View {
        GeometryReader { geo in
            // Small 노치에서는 안내 줄과 설정을 줄여 넘치지 않게 한다
            let roomy = geo.size.height >= 196
            HStack(alignment: .top, spacing: 10) {
                writer(roomy: roomy)
                    .frame(width: max(170, geo.size.width * (roomy ? 0.42 : 0.37)))
                    .frame(maxHeight: .infinity)
                memoList(roomy: roomy)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: model.store.lastDeleted?.memo.id)
        .onAppear {
            inputFocused = model.editingID == nil
            context.keepsOpen = model.isWriting
        }
        .onChange(of: model.isWriting) { context.keepsOpen = model.isWriting }
        .onDisappear {
            if model.dictation.isActive { model.dictation.stop() }
        }
        .onChange(of: model.editingID) { editFocused = model.editingID != nil }
    }

    // MARK: 왼쪽: 새 메모

    private var canSave: Bool {
        !MemoStore.normalized(model.draft).isEmpty || !model.dictation.partial.isEmpty
    }

    private func writer(roomy: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Text(verbatim: L("새 메모"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer(minLength: 4)
                if model.settings.dictationEnabled {
                    DictationButton(dictation: model.dictation) { model.toggleDictation() }
                }
            }
            // 긴 글은 여러 줄로 감싸 보인다. Return은 저장, ⌥Return은 줄 바꾸기
            ZStack(alignment: .topLeading) {
                // 글 아래 빈 곳을 눌러도 입력칸으로 간다 (글 위 클릭은 입력칸이 받는다)
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { inputFocused = true }
                TextField("", text: $model.draft,
                          prompt: Text(verbatim: L("메모를 적고 Return을 누르세요")).foregroundStyle(.white.opacity(0.35)),
                          axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                    .lineLimit(1...(roomy ? 9 : 4))
                    .focused($inputFocused)
                    .onSubmit { model.save(context: context) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            DictationStatusLine(dictation: model.dictation)
            HStack(spacing: 6) {
                if roomy {
                    Text(verbatim: L("⌥Return으로 줄 바꾸기"))
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.35))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 4)
                Button { model.save(context: context) } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "return")
                            .font(.system(size: 10, weight: .bold))
                        Text(verbatim: L("저장"))
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(canSave ? 0.9 : 0.35))
                    .padding(.horizontal, 9)
                    .frame(height: 22)
                    .background(Color.white.opacity(canSave ? 0.16 : 0.07),
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!canSave)
                .help(L("저장"))
            }
            if roomy {
                MiniToggle(title: L("저장하면 노치 닫기"), isOn: Bindable(model.settings).closeAfterSaving)
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: 오른쪽: 메모 목록

    private func memoList(roomy: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "note.text")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Text(verbatim: L("저장한 메모"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                if !model.store.memos.isEmpty {
                    Text(verbatim: L("\(model.store.memos.count)개"))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.35))
                }
                Spacer(minLength: 4)
                if let shortcut = model.shortcutText {
                    Text(verbatim: shortcut)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.35))
                        .help(L("이 키로 어디서든 메모를 엽니다"))
                }
            }
            .padding(.horizontal, 2)
            if model.store.memos.isEmpty {
                empty(roomy: roomy)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(model.store.memos) { memo in
                            MemoRow(memo: memo, model: model, editFocused: $editFocused)
                        }
                    }
                }
                .scrollIndicators(.never)
            }
            if model.store.lastDeleted != nil {
                undoBar.transition(.opacity)
            }
        }
    }

    private func empty(roomy: Bool) -> some View {
        VStack(spacing: 6) {
            Image(systemName: "note.text")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(.white.opacity(0.35))
            Text(verbatim: L("아직 메모가 없습니다"))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))
            if roomy {
                Text(verbatim: model.shortcutText.map { L("Return으로 저장 · 두 번 클릭해 고치기 · \($0) 키로 바로 열기") }
                    ?? L("Return으로 저장 · 두 번 클릭해 고치기"))
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.35))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var undoBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "trash")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
            Text(verbatim: L("메모를 지웠습니다"))
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.6))
            Spacer()
            Button(L("되돌리기")) { model.store.undoDelete() }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.accentColor)
        }
        .padding(.horizontal, 10)
        .frame(height: 24)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct MemoRow: View {
    let memo: Memo
    @Bindable var model: MemoPanelModel
    var editFocused: FocusState<Bool>.Binding
    @State private var hovering = false

    private var isEditing: Bool { model.editingID == memo.id }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if isEditing {
                TextField("", text: $model.editText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...6)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                    .focused(editFocused)
                    .onSubmit { model.commitEdit() }
                    .onExitCommand { model.cancelEdit() }
            } else {
                Text(verbatim: memo.text)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { model.beginEdit(memo) }
            }
            if hovering && !isEditing {
                HStack(spacing: 2) {
                    RowButton(symbol: model.copiedID == memo.id ? "checkmark" : "doc.on.doc", help: L("복사")) {
                        model.copy(memo)
                    }
                    RowButton(symbol: "pencil", help: L("고치기")) { model.beginEdit(memo) }
                    RowButton(symbol: "trash", help: L("지우기")) { model.delete(memo) }
                }
            } else if isEditing {
                RowButton(symbol: "checkmark", help: L("저장")) { model.commitEdit() }
            } else {
                Text(verbatim: memo.updated.formatted(.relative(presentation: .named, unitsStyle: .abbreviated)))
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.35))
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(hovering || isEditing ? 0.1 : 0.05),
                    in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .onHover { hovering = $0 }
        .contextMenu {
            Button(L("복사")) { model.copy(memo) }
            Button(L("고치기")) { model.beginEdit(memo) }
            Divider()
            Button(L("지우기"), role: .destructive) { model.delete(memo) }
        }
    }
}

private struct RowButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
                .frame(width: 22, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

/// 입력칸의 마이크 버튼
private struct DictationButton: View {
    let dictation: MemoDictation
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if dictation.state == .listening {
                    Circle()
                        .fill(Color.red.opacity(0.25))
                        .scaleEffect(1 + dictation.level * 0.6)
                        .animation(.easeOut(duration: 0.1), value: dictation.level)
                }
                switch dictation.state {
                case .preparing, .downloading:
                    ProgressView().controlSize(.mini).tint(.white)
                case .listening:
                    Image(systemName: "mic.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.red)
                default:
                    Image(systemName: "mic")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .frame(width: 22, height: 22)
            .background(Color.white.opacity(dictation.state == .listening ? 0.18 : 0.1),
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(dictation.isActive ? L("받아쓰기 멈추기") : L("받아쓰기 (말로 적기)"))
    }
}

/// 받아쓰기 상태: 듣는 중인 글, 모델 내려받기, 오류
private struct DictationStatusLine: View {
    let dictation: MemoDictation

    var body: some View {
        switch dictation.state {
        case .listening:
            line(symbol: "waveform", tint: .red,
                 text: dictation.partial.isEmpty ? L("듣는 중… 말하고 마이크를 다시 누르면 멈춥니다") : dictation.partial)
        case .downloading(let fraction):
            line(symbol: "arrow.down.circle", tint: .white.opacity(0.6),
                 text: L("받아쓰기 모델 내려받는 중 \(Int((fraction * 100).rounded()))%"))
        case .failed(let message):
            HStack(spacing: 6) {
                line(symbol: "exclamationmark.triangle.fill", tint: .orange, text: message)
                Button { dictation.dismissError() } label: {
                    Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundStyle(.white.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
        case .idle, .preparing:
            EmptyView()
        }
    }

    private func line(symbol: String, tint: Color, text: String) -> some View {
        Label {
            Text(verbatim: text).lineLimit(2).foregroundStyle(.white.opacity(0.55))
        } icon: {
            Image(systemName: symbol).foregroundStyle(tint)
        }
        .font(.system(size: 11))
        .padding(.horizontal, 10)
    }
}

/// 노치 안의 작은 켜고 끄기 줄 (메뉴를 띄우지 않는다)
private struct MiniToggle: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 6) {
            Text(verbatim: title)
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Toggle("", isOn: $isOn)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
    }
}
