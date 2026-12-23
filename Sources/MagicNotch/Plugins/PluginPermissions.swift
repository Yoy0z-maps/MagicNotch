import AppKit
import ApplicationServices
import SwiftUI

/// 플러그인을 설치한 직후 물어보는 권한.
/// 시스템 설정에서 사용자가 직접 켜야 하는 것(손쉬운 사용, 화면 기록)만 여기서 안내한다.
/// 마이크·카메라·블루투스·자동화는 기능을 처음 쓸 때 macOS가 그 자리에서 물어보므로, 설치하자마자 묻지 않는다.
enum PluginSetupPermission: String, CaseIterable, Identifiable {
    case accessibility, screenRecording

    var id: String { rawValue }

    var isGranted: Bool {
        switch self {
        case .accessibility: AXIsProcessTrusted()
        case .screenRecording: CGPreflightScreenCaptureAccess()
        }
    }

    var title: String { pluginPermissionTitle(rawValue) }

    var symbol: String {
        switch self {
        case .accessibility: "accessibility"
        case .screenRecording: "rectangle.dashed.badge.record"
        }
    }

    var reason: String {
        switch self {
        case .accessibility:
            String(localized: "창 정렬, 메뉴 막대 아이콘 숨기기, 자동 스크롤처럼 다른 앱을 다루는 기능에 씁니다. 이 권한으로 화면 내용을 저장하거나 보내지 않습니다.")
        case .screenRecording:
            String(localized: "화면을 캡처하고 녹화하는 데 씁니다. 찍은 화면은 Mac 안에만 저장됩니다.")
        }
    }

    /// macOS 요청 창을 띄운다. 이미 한 번 물어본 권한이면 macOS가 창을 띄우지 않으므로 시스템 설정의 해당 항목을 연다.
    @MainActor func request() {
        switch self {
        case .accessibility:
            PasteSimulator.requestTrustOrOpenSettings()
            return
        case .screenRecording: _ = CGRequestScreenCaptureAccess()
        }
        // 요청 창이 뜨면 Magic Notch가 비활성이 된다. 1초 뒤에도 활성 상태면 창이 안 뜬 것이다.
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            if NSApp.isActive, !isGranted { openSettings() }
        }
    }

    func openSettings() {
        let anchor = switch self {
        case .accessibility: "Privacy_Accessibility"
        case .screenRecording: "Privacy_ScreenCapture"
        }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") {
            NSWorkspace.shared.open(url)
        }
    }

    /// 플러그인이 선언한 권한 중 설치 직후 물어볼 것
    static func setup(from declared: [String]) -> [PluginSetupPermission] {
        allCases.filter { declared.contains($0.rawValue) }
    }

    /// 기능을 처음 쓸 때 macOS가 물어보는 권한 (안내만)
    static func later(from declared: [String]) -> [String] {
        declared.filter { PluginSetupPermission(rawValue: $0) == nil }
    }
}

/// 플러그인 설치 직후 띄우는 권한 안내 창
@MainActor
final class PluginPermissionWindowController {
    static let shared = PluginPermissionWindowController()
    private var window: NSWindow?

    /// 아직 허용하지 않은 권한이 있을 때만 띄운다
    func showIfNeeded(name: String, symbol: String, declared: [String]) {
        let setup = PluginSetupPermission.setup(from: declared)
        guard setup.contains(where: { !$0.isGranted }) else { return }
        let model = PluginPermissionModel(name: name, symbol: symbol, permissions: setup,
                                          later: PluginSetupPermission.later(from: declared))
        let view = PluginPermissionView(model: model) { [weak self] in self?.close() }
        let hosting = NSHostingView(rootView: view)
        hosting.sizingOptions = [.preferredContentSize]

        window?.close()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 300),
                              styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = String(localized: "\(name) 권한")
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.contentView = hosting
        window.setContentSize(hosting.fittingSize)
        window.center()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        self.window = window
        model.startWatching()
    }

    func close() {
        window?.close()
        window = nil
    }
}

@MainActor
@Observable
final class PluginPermissionModel {
    let name: String
    let symbol: String
    let permissions: [PluginSetupPermission]
    let later: [String]
    private(set) var granted: Set<PluginSetupPermission> = []
    @ObservationIgnored private var timer: Timer?
    /// 스냅샷용: 실제 권한 대신 이 값을 쓴다
    @ObservationIgnored var debugGranted: Set<PluginSetupPermission>? { didSet { refresh() } }

    init(name: String, symbol: String, permissions: [PluginSetupPermission], later: [String]) {
        self.name = name
        self.symbol = symbol
        self.permissions = permissions
        self.later = later
        refresh()
    }

    var allGranted: Bool { permissions.allSatisfy(granted.contains) }

    /// 권한은 시스템 설정에서 바뀌므로 창이 열려 있는 동안 1초마다 확인한다
    func startWatching() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func stopWatching() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        let now = debugGranted ?? Set(permissions.filter(\.isGranted))
        if now != granted { granted = now }
    }
}

struct PluginPermissionView: View {
    @Bindable var model: PluginPermissionModel
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: model.symbol)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(model.name) 설치됨").font(.headline)
                    Text(model.allGranted ? String(localized: "필요한 권한을 모두 허용했습니다.")
                                          : String(localized: "제대로 동작하려면 아래 권한을 허용해 주세요."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 0) {
                ForEach(model.permissions) { permission in
                    row(permission)
                    if permission != model.permissions.last { Divider() }
                }
            }
            .padding(.horizontal, 12)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            if model.permissions.contains(.screenRecording), !model.granted.contains(.screenRecording) {
                Text("화면 기록을 허용하면 macOS가 Magic Notch를 다시 열지 물어봅니다. 다시 열어야 적용됩니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !model.later.isEmpty {
                Text(verbatim: String(localized: "\(model.later.map(pluginPermissionTitle).formatted(.list(type: .and))) 권한은 그 기능을 처음 쓸 때 macOS가 물어봅니다."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button(model.allGranted ? String(localized: "완료") : String(localized: "나중에")) {
                    model.stopWatching()
                    close()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .padding(.top, 8)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .onDisappear { model.stopWatching() }
    }

    private func row(_ permission: PluginSetupPermission) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: permission.symbol)
                .font(.system(size: 16))
                .foregroundStyle(Color.accentColor)
                .frame(width: 22)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(permission.title).font(.body.weight(.medium))
                Text(permission.reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if model.granted.contains(permission) {
                Label("허용됨", systemImage: "checkmark.circle.fill")
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(.green)
                    .font(.callout)
            } else {
                Button("허용…") { permission.request() }
            }
        }
        .padding(.vertical, 10)
    }
}
