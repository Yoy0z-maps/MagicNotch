import SwiftUI
import UniformTypeIdentifiers

// MARK: - Layout settings

struct LayoutSettingsView: View {
    @ObservedObject var displayLayout: DisplayLayoutManager
    @Binding var profile: LayoutProfile
    var onTriggerTest: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    DisplayListSection(displayLayout: displayLayout)
                    PlacementListSection(profile: $profile, displayLayout: displayLayout)
                    TriggerSection(profile: $profile, onTest: onTriggerTest)
                }
                .padding(20)
            }
        }
    }
}

// MARK: - Display list

struct DisplayListSection: View {
    @ObservedObject var displayLayout: DisplayLayoutManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("감지된 디스플레이"))
                .font(.headline)
                .foregroundColor(.secondary)

            VStack(spacing: 4) {
                ForEach(Array(displayLayout.screens.enumerated()), id: \.offset) { idx, screen in
                    HStack {
                        Image(systemName: idx == 0 ? "laptopcomputer" : "display")
                            .foregroundColor(.accentColor)
                            .frame(width: 20)
                        Text(displayLayout.screenName(screen, index: idx))
                        Spacer()
                        Text(L("\(Int(screen.frame.width)) × \(Int(screen.frame.height))"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 10)
                }
            }
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }
}

// MARK: - Placement list

struct PlacementListSection: View {
    @Binding var profile: LayoutProfile
    @ObservedObject var displayLayout: DisplayLayoutManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L("앱 배치 설정"))
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                Button {
                    profile.placements.append(AppPlacement(
                        displayName: L("새 앱"),
                        bundleName: "",
                        processName: "",
                        screenIndex: 0,
                        region: .fullScreen
                    ))
                } label: {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 6) {
                // Header row
                HStack(spacing: 6) {
                    Spacer().frame(width: 30)
                    Text(L("앱")).frame(width: 180, alignment: .leading)
                        .font(.caption).foregroundColor(.secondary)
                    Text(L("디스플레이")).frame(width: 140, alignment: .leading)
                        .font(.caption).foregroundColor(.secondary)
                    Text(L("배치")).frame(width: 100, alignment: .leading)
                        .font(.caption).foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 10)

                // Index-based binding prevents a stale-index crash that occurs when
                // SwiftUI tries to evaluate a ForEach element after it has been deleted.
                ForEach(profile.placements.indices, id: \.self) { idx in
                    if idx < profile.placements.count {
                        PlacementRow(
                            placement: $profile.placements[idx],
                            displayLayout: displayLayout,
                            onDelete: {
                                guard idx < profile.placements.count else { return }
                                profile.placements.remove(at: idx)
                            }
                        )
                    }
                }
            }
            .padding(10)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }
}

// MARK: - Placement row

struct PlacementRow: View {
    @Binding var placement: AppPlacement
    @ObservedObject var displayLayout: DisplayLayoutManager
    var onDelete: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            // 활성화 토글
            Toggle(L(""), isOn: $placement.isEnabled)
                .labelsHidden()
                .frame(width: 30)

            // 앱 선택 버튼 + 이름 표시
            AppPickerButton(placement: $placement)
                .frame(width: 180)

            // 디스플레이 선택
            Picker(L(""), selection: $placement.screenIndex) {
                ForEach(Array(displayLayout.screens.enumerated()), id: \.offset) { idx, screen in
                    Text(displayLayout.screenName(screen, index: idx)).tag(idx)
                }
            }
            .frame(width: 140)
            .pickerStyle(.menu)

            // 배치 영역 선택
            Picker(L(""), selection: $placement.region) {
                ForEach(PlacementRegion.allCases, id: \.self) { region in
                    Text(region.displayName).tag(region)
                }
            }
            .frame(width: 100)
            .pickerStyle(.menu)

            Spacer()

            Button { onDelete() } label: {
                Image(systemName: "minus.circle").foregroundColor(.red)
            }
            .buttonStyle(.plain)
        }
        .opacity(placement.isEnabled ? 1.0 : 0.45)
    }
}

// MARK: - App picker button

struct AppPickerButton: View {
    @Binding var placement: AppPlacement

    var body: some View {
        Button {
            pickApp()
        } label: {
            HStack(spacing: 4) {
                // 앱 아이콘
                if let icon = appIcon {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 18, height: 18)
                } else {
                    Image(systemName: "app.dashed")
                        .frame(width: 18, height: 18)
                        .foregroundColor(.secondary)
                }

                // 앱 이름
                Text(placement.displayName.isEmpty ? L("앱 선택…") : placement.displayName)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .foregroundColor(placement.bundleName.isEmpty ? .secondary : .primary)

                Spacer()
                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(6)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.secondary.opacity(0.3)))
        }
        .buttonStyle(.plain)
    }

    /// Looks up the app icon from NSWorkspace using the bundle identifier (preferred)
    /// or by searching well-known installation paths as a fallback.
    private var appIcon: NSImage? {
        guard !placement.bundleName.isEmpty,
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID ?? "")
                     ?? findAppURL(named: placement.bundleName)
        else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    private var bundleID: String? {
        guard let url = findAppURL(named: placement.bundleName) else { return nil }
        return Bundle(url: url)?.bundleIdentifier
    }

    /// Searches common app installation directories for `<name>.app`.
    private func findAppURL(named name: String) -> URL? {
        let searchPaths = [
            "/Applications/\(name).app",
            "/Applications/\(name).app",
            "\(NSHomeDirectory())/Applications/\(name).app",
            "/System/Applications/\(name).app"
        ]
        for path in searchPaths {
            let url = URL(fileURLWithPath: path)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    /// Opens an NSOpenPanel filtered to .app bundles and populates all three
    /// name fields from the selected bundle's Info.plist.
    ///
    /// Why three names?
    /// - `displayName`  — human-readable label in Preferences (CFBundleDisplayName)
    /// - `bundleName`   — AppleScript `tell application "..."` target (CFBundleName)
    /// - `processName`  — System Events `tell process "..."` target (CFBundleExecutable)
    private func pickApp() {
        let panel = NSOpenPanel()
        panel.title = L("앱 선택")
        panel.message = L("배치할 앱을 선택하세요")
        panel.allowedContentTypes = [UTType.applicationBundle]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let bundle = Bundle(url: url)
        // 표시 이름: CFBundleDisplayName → CFBundleName → 파일명
        let displayName = (bundle?.infoDictionary?["CFBundleDisplayName"] as? String)
            ?? (bundle?.infoDictionary?["CFBundleName"] as? String)
            ?? url.deletingPathExtension().lastPathComponent

        // AppleScript `tell application "..."` 이름 = CFBundleName 또는 파일명
        let bundleName = (bundle?.infoDictionary?["CFBundleName"] as? String)
            ?? url.deletingPathExtension().lastPathComponent

        // System Events 프로세스 이름 = CFBundleExecutable
        let processName = (bundle?.infoDictionary?["CFBundleExecutable"] as? String)
            ?? url.deletingPathExtension().lastPathComponent

        placement.displayName = displayName
        placement.bundleName  = bundleName
        placement.processName = processName
    }
}

// MARK: - Trigger section

struct TriggerSection: View {
    @Binding var profile: LayoutProfile
    var onTest: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("트리거 설정"))
                .font(.headline)
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                Toggle(L("박수 두 번으로 작업 공간 열기"), isOn: $profile.clapEnabled)

                if profile.clapEnabled {
                    HStack {
                        Text(L("감도")).fixedSize()
                        Slider(
                            value: Binding(
                                get: { Double(1.0 - profile.clapThreshold) },
                                set: { profile.clapThreshold = Float(1.0 - $0) }
                            ),
                            in: 0...0.95
                        )
                        Text(sensitivityLabel)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(minWidth: 64, alignment: .leading)   // 언어마다 길이가 달라 고정 폭 대신 최소 폭
                    }
                }

                // Magic Notch: mac-magic gesture_watcher.py 이식
                Toggle(L("카메라: 양손을 모았다가 벌리면 작업 공간 열기"), isOn: $profile.gestureEnabled)
                if profile.gestureEnabled {
                    Text(L("켜 두는 동안 카메라를 계속 씁니다(초록 표시등). 손 위치는 이 Mac 안에서만 분석합니다."))
                        .font(.caption).foregroundColor(.secondary)
                }

                HStack {
                    Text(L("트리거 사운드:"))
                    if let path = profile.triggerSoundPath {
                        Text(URL(fileURLWithPath: path).lastPathComponent)
                            .font(.caption).foregroundColor(.secondary)
                        Button(L("제거")) { profile.triggerSoundPath = nil }
                            .buttonStyle(.plain).foregroundColor(.red).font(.caption)
                    } else {
                        Text(L("없음")).foregroundColor(.secondary).font(.caption)
                    }
                    Button(L("선택")) { chooseSoundFile() }
                }

                Divider()

                Text(L("iPhone 근접 감지 플러그인을 설치하면 iPhone이 가까이 올 때도 엽니다."))
                    .font(.caption).foregroundColor(.secondary)

                HStack {
                    Button(L("지금 테스트")) { onTest() }
                        .buttonStyle(.borderedProminent)
                    Text(L("현재 설정대로 앱을 즉시 배치합니다."))
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .padding(12)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }

    private var sensitivityLabel: String {
        let s = 1.0 - Double(profile.clapThreshold)
        switch s {
        case 0..<0.3: return L("낮음")
        case 0.3..<0.6: return L("보통")
        default: return L("높음")
        }
    }

    private func chooseSoundFile() {
        let panel = NSOpenPanel()
        panel.title = L("트리거 사운드 선택")
        panel.allowedContentTypes = [.audio, .aiff, .mp3, UTType("public.aifc-audio")].compactMap { $0 }
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            profile.triggerSoundPath = url.path
        }
    }
}
