import AppKit
import MagicNotchCore
import SwiftUI

/// 첫 실행 안내 화면
struct OnboardingView: View {
    @Bindable var model: OnboardingModel

    var body: some View {
        VStack(spacing: 0) {
            progress
                .padding(.top, 34)
                .opacity(OnboardingModel.Step.tasks.contains(model.step) ? 1 : 0)
            Spacer(minLength: 12)
            content
                .frame(maxWidth: 460)
                .id(model.step)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
            Spacer(minLength: 12)
            footer
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 24)
        .frame(minWidth: 520, maxWidth: .infinity, minHeight: 520, maxHeight: .infinity)
        .background(OnboardingBackground())
        .environment(\.colorScheme, .dark)
        .animation(.spring(response: 0.4, dampingFraction: 0.86), value: model.step)
        .animation(.easeOut(duration: 0.2), value: model.completed)
    }

    // MARK: 진행 표시

    private var progress: some View {
        HStack(spacing: 8) {
            ForEach(OnboardingModel.Step.tasks) { step in
                Capsule()
                    .fill(color(for: step))
                    .frame(width: step == model.step ? 22 : 8, height: 8)
            }
        }
    }

    private func color(for step: OnboardingModel.Step) -> Color {
        if model.isCompleted(step) { return .green }
        return step == model.step ? .white : .white.opacity(0.25)
    }

    // MARK: 단계 내용

    @ViewBuilder
    private var content: some View {
        switch model.step {
        case .welcome: welcome
        case .notch: notchStep
        case .clipboard: clipboardStep
        case .tray: trayStep
        case .permission: permissionStep
        case .plugins: pluginsStep
        case .done: doneStep
        }
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 112, height: 112)
                .shadow(color: .purple.opacity(0.45), radius: 24, y: 6)
            Text("Magic Notch에 오신 것을 환영합니다")
                .font(.system(size: 26, weight: .bold))
                .multilineTextAlignment(.center)
            Text("노치 하나에 클립보드, 음악, 파일 트레이, 창 정렬을 모았습니다. 1분 정도 직접 써 보면서 익혀 보세요.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var notchStep: some View {
        StepLayout(symbol: "rectangle.topthird.inset.filled", tint: .purple,
                   title: "노치 열기",
                   message: "화면 맨 위 가운데 노치에 마우스를 올리거나 클릭해 보세요. 노치가 없는 화면에서는 위쪽 가운데의 아일랜드가 같은 일을 합니다.") {
            TaskRow(text: "노치를 열어 보세요", done: model.isCompleted(.notch))
        }
    }

    private var clipboardStep: some View {
        StepLayout(symbol: "doc.on.clipboard.fill", tint: .green,
                   title: "클립보드 기록",
                   message: "복사한 글자·이미지·파일을 기억해 두었다가 다시 붙여넣을 수 있습니다. 기록은 이 Mac에만 암호화해 저장합니다.") {
            HStack(spacing: 10) {
                Text(OnboardingModel.sampleSentence)
                    .textSelection(.enabled)
                    .font(.callout)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                Button("복사") { model.copySample() }
            }
            TaskRow(text: "위 문장을 복사하기 (⌘C)", done: model.copied || model.isCompleted(.clipboard))
            TaskRow(text: "⇧⌘V를 눌러 기록 열기", done: model.isCompleted(.clipboard))
        }
    }

    private var trayStep: some View {
        StepLayout(symbol: "tray.and.arrow.down.fill", tint: .blue,
                   title: "파일 트레이",
                   message: "파일을 노치로 끌어다 잠시 두었다가, 필요한 앱으로 다시 끌어 쓰세요. 원본 파일은 그대로 있습니다.") {
            if let url = model.sampleFile {
                HStack(spacing: 10) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                        .resizable()
                        .frame(width: 32, height: 32)
                    Text(url.lastPathComponent)
                        .font(.callout)
                    Spacer()
                    Image(systemName: "hand.draw")
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                .onDrag { NSItemProvider(contentsOf: url) ?? NSItemProvider() }
                .help("이 파일을 노치로 끌어 보세요")
            }
            TaskRow(text: "파일을 노치로 끌어다 놓기", done: model.isCompleted(.tray))
        }
    }

    private var permissionStep: some View {
        StepLayout(symbol: "hand.raised.fill", tint: .orange,
                   title: "손쉬운 사용 권한",
                   message: "바로 붙여넣기, 창 정렬, 볼륨·밝기 키 표시에 필요합니다. Magic Notch는 이 권한으로 창을 옮기고 키 입력을 대신 보낼 뿐, 아무것도 밖으로 보내지 않습니다.") {
            HStack {
                TaskRow(text: "Magic Notch 허용하기", done: model.trusted)
                Spacer()
                if !model.trusted {
                    Button("권한 허용…") { model.requestPermission() }
                }
            }
            if !model.trusted {
                Text("시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 Magic Notch를 켜세요. 나중에 해도 됩니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var pluginsStep: some View {
        StepLayout(symbol: "puzzlepiece.extension.fill", tint: .indigo,
                   title: "플러그인으로 기능 더하기",
                   message: "필요한 기능만 골라 설치하세요. 새 플러그인이 나오면 앱을 업데이트하지 않아도 설정 → 플러그인에서 바로 설치할 수 있습니다.") {
            OnboardingPluginList(model: model)
        }
    }

    private var doneStep: some View {
        VStack(spacing: 18) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(.green)
                .symbolEffect(.bounce, value: model.step)
            Text("준비 끝!")
                .font(.system(size: 28, weight: .bold))
            Text("메뉴 막대의 마법봉 아이콘을 누르면 노치가 열리고, 오른쪽 클릭하면 설정과 메뉴가 나옵니다.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
                ShortcutRow(keys: "⇧⌘V", text: "클립보드 기록")
                if model.services.plugins.isInstalled("windowsnap") {
                    ShortcutRow(keys: "⌃⌥← / ⌃⌥→", text: "창 정렬")
                }
                if model.services.plugins.isInstalled("capture") {
                    ShortcutRow(keys: "⌥⇧4", text: "영역 캡처")
                }
            }
            .padding(14)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            LaunchAtLoginToggle()
        }
    }

    // MARK: 아래 버튼

    @ViewBuilder
    private var footer: some View {
        switch model.step {
        case .welcome:
            HStack {
                Button(String(localized: "onboarding.skip", defaultValue: "건너뛰기")) { model.finish() }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("시작하기") { model.next() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
        case .done:
            HStack {
                Button("이전") { model.back() }
                    .controlSize(.large)
                Spacer()
                Button("Magic Notch 시작하기") { model.finish() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
        default:
            HStack {
                Button("안내 건너뛰기") { model.finish() }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("이전") { model.back() }
                    .controlSize(.large)
                if model.isCompleted(model.step) {
                    Button("계속") { model.next() }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("이 단계 건너뛰기") { model.next() }
                        .controlSize(.large)
                }
            }
        }
    }
}

// MARK: - 구성 요소

/// 단계 공통 틀: 아이콘, 제목, 설명, 할 일 카드
private struct StepLayout<Tasks: View>: View {
    let symbol: String
    let tint: Color
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    @ViewBuilder let tasks: Tasks

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: tint.opacity(0.4), radius: 14, y: 4)
            Text(title)
                .font(.system(size: 24, weight: .bold))
            Text(message)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 10) {
                tasks
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(.white.opacity(0.08)))
        }
    }
}

private struct TaskRow: View {
    let label: Text
    let done: Bool

    init(text: LocalizedStringKey, done: Bool) {
        label = Text(text)
        self.done = done
    }

    /// 이미 번역된 글 (플러그인이 준 안내)
    init(verbatim: String, done: Bool) {
        label = Text(verbatim: verbatim)
        self.done = done
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle.dashed")
                .font(.system(size: 18))
                .foregroundStyle(done ? .green : .secondary)
                .contentTransition(.symbolEffect(.replace))
            label
                .font(.callout.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
            if done {
                Text("완료")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.green)
                    .transition(.opacity)
            }
        }
    }
}

private struct ShortcutRow: View {
    let keys: String
    let text: LocalizedStringKey

    var body: some View {
        GridRow {
            Text(verbatim: keys)
                .font(.callout.monospaced().weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}

private struct LaunchAtLoginToggle: View {
    @State private var enabled = LaunchAtLogin.isEnabled

    var body: some View {
        Toggle("로그인할 때 Magic Notch 자동 실행", isOn: $enabled)
            .toggleStyle(.switch)
            .onChange(of: enabled) { _, newValue in
                try? LaunchAtLogin.set(newValue)
                enabled = LaunchAtLogin.isEnabled
            }
    }
}

/// 앱 아이콘과 같은 한밤 색 배경
private struct OnboardingBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.16), Color(red: 0.11, green: 0.07, blue: 0.24)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color.purple.opacity(0.35), .clear], center: .top, startRadius: 10, endRadius: 360)
        }
        .ignoresSafeArea()
    }
}

/// 환영 화면의 플러그인 목록: 설치 버튼과, 설치한 뒤 "직접 해 보기"
private struct OnboardingPluginList: View {
    let model: OnboardingModel
    private var plugins: PluginManager { model.services.plugins }
    private var languages: [String] { Bundle.main.preferredLocalizations }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if plugins.catalog.isEmpty {
                if case .failed(let message) = plugins.catalogState {
                    Label(message, systemImage: "wifi.exclamationmark")
                        .foregroundStyle(.orange)
                        .font(.callout)
                    Text("지금 건너뛰어도 나중에 설정 → 플러그인에서 설치할 수 있습니다.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("다시 시도") { Task { await plugins.refreshCatalog() } }
                } else {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("플러그인 목록을 불러오는 중…").foregroundStyle(.secondary)
                    }
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(plugins.catalog) { entry in
                            row(entry)
                        }
                    }
                }
                .frame(maxHeight: 230)
                Button {
                    PluginStoreWindowController.shared.show(services: model.services)
                } label: {
                    Label("플러그인 스토어에서 소개와 스크린샷 보기", systemImage: "puzzlepiece.extension")
                }
                .buttonStyle(.link)
            }
        }
        .task {
            if plugins.catalogState != .loaded { await plugins.refreshCatalog() }
        }
    }

    private func row(_ entry: PluginCatalog.Entry) -> some View {
        let installed = plugins.installed.first { $0.id == entry.id }
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: entry.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Color.indigo.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: entry.localizedName(preferred: languages))
                    .font(.callout.weight(.semibold))
                Text(verbatim: entry.localizedSummary(preferred: languages))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let installed, let tryIt = installed.info.tryIt {
                    TaskRow(verbatim: tryIt, done: installed.info.tryItEvent.map(model.pluginEvents.contains) ?? false)
                        .padding(.top, 4)
                }
                if let error = plugins.installErrors[entry.id] {
                    Text(verbatim: error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            Spacer(minLength: 8)
            if plugins.busy.contains(entry.id) {
                ProgressView().controlSize(.small)
            } else if installed != nil {
                Label("설치됨", systemImage: "checkmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.green)
            } else {
                Button("설치") { Task { await plugins.install(entry, askForPermissions: true) } }
            }
        }
    }
}
