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

    init(store: MemoStore, settings: MemoSettings) {
        self.store = store
        self.settings = settings
    }

    /// 글을 쓰는 중이면 마우스가 노치 밖으로 나가도 접지 않는다
    var isWriting: Bool { !draft.isEmpty || editingID != nil }

    func save(context: PluginNotchContext) {
        guard store.add(draft) != nil else { return }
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
        VStack(alignment: .leading, spacing: 8) {
            input
            if model.store.memos.isEmpty {
                empty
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
        .animation(.easeOut(duration: 0.15), value: model.store.lastDeleted?.memo.id)
        .onAppear {
            inputFocused = model.editingID == nil
            context.keepsOpen = model.isWriting
        }
        .onChange(of: model.isWriting) { context.keepsOpen = model.isWriting }
        .onChange(of: model.editingID) { editFocused = model.editingID != nil }
    }

    private var input: some View {
        HStack(spacing: 8) {
            Image(systemName: "square.and.pencil")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
            TextField("", text: $model.draft,
                      prompt: Text(verbatim: L("메모를 적고 Return을 누르세요")).foregroundStyle(.white.opacity(0.35)))
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .focused($inputFocused)
                .onSubmit { model.save(context: context) }
            if !MemoStore.normalized(model.draft).isEmpty {
                Button { model.save(context: context) } label: {
                    Image(systemName: "return")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
                .help(L("저장"))
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "note.text")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(.white.opacity(0.35))
            Text(verbatim: L("아직 메모가 없습니다"))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))
            Text(verbatim: L("Return으로 저장 · 두 번 클릭해 고치기 · ⌃⌥N으로 바로 열기"))
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.35))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                TextField("", text: $model.editText)
                    .textFieldStyle(.plain)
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
