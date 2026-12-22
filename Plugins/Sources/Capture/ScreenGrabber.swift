import AppKit
import CoreGraphics
@preconcurrency import ScreenCaptureKit

/// 화면 하나를 찍어 둔 것 (영역 선택 화면의 배경, 잘라 내기 원본)
struct ScreenSnapshot {
    let screen: NSScreen
    let display: SCDisplay
    /// 점 → 픽셀 배율
    let scale: CGFloat
    let image: CGImage

    /// 화면 좌표(왼쪽 위 원점, 점)의 사각형을 픽셀로 잘라 낸다
    func crop(_ rect: CGRect) -> CGImage? {
        let pixels = CGRect(x: rect.minX * scale, y: rect.minY * scale, width: rect.width * scale, height: rect.height * scale)
            .integral
            .intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard !pixels.isEmpty else { return nil }
        return image.cropping(to: pixels)
    }
}

/// ScreenCaptureKit으로 화면·창을 찍는다
enum ScreenGrabber {
    enum GrabError: LocalizedError {
        case noPermission
        case noDisplay
        case failed

        var errorDescription: String? {
            switch self {
            case .noPermission: L("화면 기록 권한이 필요합니다")
            case .noDisplay: L("화면을 찾지 못했습니다")
            case .failed: L("캡처하지 못했습니다")
            }
        }
    }

    static var hasPermission: Bool { CGPreflightScreenCaptureAccess() }

    /// 권한이 없으면 시스템 안내를 한 번 띄우고 설정을 연다
    @MainActor
    static func requestPermission() {
        if !CGRequestScreenCaptureAccess(),
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    static func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber).map { CGDirectDisplayID($0.uint32Value) }
    }

    static func shareableContent() async throws -> SCShareableContent {
        do {
            return try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        } catch {
            throw hasPermission ? GrabError.failed : GrabError.noPermission
        }
    }

    /// 이 앱의 떠 있는 창들 (노치·빠른 미리보기·선택 화면): 캡처에서 뺀다
    static func ownFloatingWindows(in content: SCShareableContent) -> [SCWindow] {
        let pid = ProcessInfo.processInfo.processIdentifier
        return content.windows.filter { $0.owningApplication?.processID == pid && $0.windowLayer > 0 }
    }

    /// 모든 화면을 찍어 둔다 (선택 화면을 띄우기 전에)
    @MainActor
    static func snapshotScreens(_ screens: [NSScreen] = NSScreen.screens) async throws -> [ScreenSnapshot] {
        let content = try await shareableContent()
        let excluded = ownFloatingWindows(in: content)
        var result: [ScreenSnapshot] = []
        for screen in screens {
            guard let id = displayID(of: screen), let display = content.displays.first(where: { $0.displayID == id }) else { continue }
            let scale = screen.backingScaleFactor
            let filter = SCContentFilter(display: display, excludingWindows: excluded)
            let config = SCStreamConfiguration()
            config.width = Int(CGFloat(display.width) * scale)
            config.height = Int(CGFloat(display.height) * scale)
            config.showsCursor = false
            config.captureResolution = .best
            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            result.append(ScreenSnapshot(screen: screen, display: display, scale: scale, image: image))
        }
        guard !result.isEmpty else { throw GrabError.noDisplay }
        return result
    }

    /// 창 하나를 찍는다 (다른 창에 가려도 그 창만). `shadow`면 그림자와 투명 배경을 넣는다.
    static func captureWindow(id windowID: CGWindowID, shadow: Bool) async throws -> (CGImage, CGFloat) {
        let content = try await shareableContent()
        guard let window = content.windows.first(where: { $0.windowID == windowID }) else { throw GrabError.failed }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        let scale = CGFloat(filter.pointPixelScale)
        let config = SCStreamConfiguration()
        config.width = Int(filter.contentRect.width * scale)
        config.height = Int(filter.contentRect.height * scale)
        config.showsCursor = false
        config.captureResolution = .best
        config.ignoreShadowsSingleWindow = !shadow
        config.shouldBeOpaque = !shadow
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return (image, scale)
    }

    /// 화면의 한 영역을 지금 모습으로 찍는다 (스크롤 캡처). 이 앱의 창은 모두 뺀다.
    static func captureRegion(display: SCDisplay, rect: CGRect, scale: CGFloat) async throws -> CGImage {
        let content = try await shareableContent()
        let pid = ProcessInfo.processInfo.processIdentifier
        let own = content.applications.filter { $0.processID == pid }
        guard let current = content.displays.first(where: { $0.displayID == display.displayID }) else { throw GrabError.noDisplay }
        let filter = SCContentFilter(display: current, excludingApplications: own, exceptingWindows: [])
        let config = SCStreamConfiguration()
        config.sourceRect = rect
        config.width = Int(rect.width * scale)
        config.height = Int(rect.height * scale)
        config.showsCursor = false
        config.captureResolution = .best
        return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
    }
}

/// 화면 위 창 목록 (앞에 있는 창부터, 왼쪽 위 원점 전역 좌표)
struct WindowInfo {
    let id: CGWindowID
    let frame: CGRect
    let ownerName: String

    static func onScreen() -> [WindowInfo] {
        let pid = Int(ProcessInfo.processInfo.processIdentifier)
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return list.compactMap { info in
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  (info[kCGWindowOwnerPID as String] as? Int) != pid,
                  (info[kCGWindowAlpha as String] as? Double ?? 1) > 0.01,
                  let number = info[kCGWindowNumber as String] as? Int,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict),
                  bounds.width > 40, bounds.height > 30 else { return nil }
            return WindowInfo(id: CGWindowID(number), frame: bounds, ownerName: info[kCGWindowOwnerName as String] as? String ?? "")
        }
    }
}

extension NSScreen {
    /// 이 화면의 프레임을 왼쪽 위 원점 전역 좌표로
    var topLeftFrame: CGRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? frame.height
        return CGRect(x: frame.minX, y: primaryHeight - frame.maxY, width: frame.width, height: frame.height)
    }

    /// 마우스가 있는 화면
    static var underMouse: NSScreen? {
        let location = NSEvent.mouseLocation
        return screens.first { NSMouseInRect(location, $0.frame, false) } ?? main
    }
}
