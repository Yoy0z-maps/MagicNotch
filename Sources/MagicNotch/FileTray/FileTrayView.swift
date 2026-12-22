import SwiftUI

/// 파일 트레이 탭: 노치에 끌어다 놓은 파일을 보관했다가 다시 끌어내 쓴다.
struct FileTrayView: View {
    @Bindable var model: NotchViewModel

    private var tray: FileTrayStore { model.services.tray }

    var body: some View {
        VStack(spacing: 8) {
            if tray.items.isEmpty {
                DropHint(isTargeted: model.isDropTargeted)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92, maximum: 110), spacing: 8)], spacing: 8) {
                        ForEach(tray.items) { item in
                            TrayTile(item: item, tray: tray, plugins: model.services.plugins)
                        }
                    }
                }
                .scrollIndicators(.never)

                HStack {
                    Text("끌어서 다른 앱에 놓기 · 더블클릭으로 열기")
                    Spacer()
                    Button("모두 비우기") { tray.clear() }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white.opacity(0.6))
                }
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.35))
            }
        }
        .onAppear { tray.pruneMissing() }
    }
}

private struct DropHint: View {
    let isTargeted: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: isTargeted ? "tray.and.arrow.down.fill" : "tray.and.arrow.down")
                .font(.system(size: 28))
            Text(isTargeted ? "놓으면 트레이에 보관합니다" : "파일을 노치로 끌어다 놓으세요")
                .font(.system(size: 12, weight: .medium))
            Text("원본은 그대로 두고 위치만 기억합니다")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.35))
        }
        .foregroundStyle(.white.opacity(isTargeted ? 0.9 : 0.5))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                .foregroundStyle(.white.opacity(isTargeted ? 0.6 : 0.18))
        )
    }
}

private struct TrayTile: View {
    let item: FileTrayStore.Item
    let tray: FileTrayStore
    let plugins: PluginManager
    @State private var hovering = false

    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: tray.icon(for: item))
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 44, height: 44)
            Text(item.name)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .truncationMode(.middle)
        }
        .frame(maxWidth: .infinity)
        .padding(6)
        .background(Color.white.opacity(hovering ? 0.12 : 0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if hovering {
                Button {
                    tray.remove(item.id)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .buttonStyle(.plain)
                .padding(3)
            }
        }
        .onHover { hovering = $0 }
        .onTapGesture(count: 2) { tray.open(item) }
        .onDrag { NSItemProvider(contentsOf: item.url) ?? NSItemProvider() }
        .contextMenu {
            Button("열기") { tray.open(item) }
            Button("Finder에서 보기") { tray.reveal(item) }
            let actions = plugins.fileActions(for: [item.url])
            if !actions.isEmpty {
                Divider()
                ForEach(actions) { action in
                    Button {
                        action.perform([item.url])
                    } label: {
                        Label(action.title, systemImage: action.symbol)
                    }
                }
            }
            Divider()
            Button("트레이에서 제거") { tray.remove(item.id) }
        }
        .help(item.url.path)
    }
}
