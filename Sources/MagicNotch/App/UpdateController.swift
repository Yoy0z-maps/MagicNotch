import AppKit
import Observation
import Sparkle

/// 자동 업데이트 (Sparkle 2). 계획과 릴리스 흐름은 docs/AUTO_UPDATE.md.
///
/// - 하루 한 번 appcast(GitHub 최신 릴리스의 appcast.xml)를 확인한다. 주소와 공개 키는 Info.plist(SUFeedURL, SUPublicEDKey).
/// - 메뉴 막대 앱이라 "부드러운 알림"을 쓴다: 예약된 확인에서 새 버전을 찾으면 Sparkle 창을 바로 띄우지 않고
///   노치 옆 피크와 메뉴 항목으로 알린다. 사용자가 메뉴를 누르면 그때 Sparkle 창이 뜬다.
@MainActor
@Observable
final class UpdateController: NSObject {
    /// 예약된 확인에서 찾았지만 사용자가 아직 보지 않은 새 버전 (예: "0.3.1")
    private(set) var pendingVersion: String?
    /// 자동 확인 켬/끔 등 설정 화면이 다시 그려지도록 바꿀 때마다 올리는 값
    private(set) var revision = 0

    /// 노치 옆 피크로 알리기 (AppDelegate가 연결)
    @ObservationIgnored var onGentleReminder: ((String) -> Void)?
    /// 메뉴 항목 제목을 바꾸기 (AppDelegate가 연결)
    @ObservationIgnored var onPendingVersionChange: ((String?) -> Void)?

    @ObservationIgnored private var controller: SPUStandardUpdaterController!

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self)
    }

    func start() {
        controller.startUpdater()
    }

    private var updater: SPUUpdater { controller.updater }

    @objc func checkForUpdates(_ sender: Any?) {
        controller.checkForUpdates(sender)
    }

    var canCheckForUpdates: Bool {
        _ = revision
        return updater.canCheckForUpdates
    }

    var automaticallyChecks: Bool {
        get { _ = revision; return updater.automaticallyChecksForUpdates }
        set { updater.automaticallyChecksForUpdates = newValue; revision += 1 }
    }

    var automaticallyDownloads: Bool {
        get { _ = revision; return updater.automaticallyDownloadsUpdates }
        set { updater.automaticallyDownloadsUpdates = newValue; revision += 1 }
    }

    /// Sparkle이 자동 설치를 허용하는지 (자동 확인이 꺼져 있으면 false)
    var allowsAutomaticDownloads: Bool {
        _ = revision
        return updater.allowsAutomaticUpdates && updater.automaticallyChecksForUpdates
    }

    var lastCheckDate: Date? {
        _ = revision
        return updater.lastUpdateCheckDate
    }

    private func setPending(_ version: String?) {
        guard pendingVersion != version else { return }
        pendingVersion = version
        onPendingVersionChange?(version)
    }
}

// MARK: - 부드러운 알림 (SPUStandardUserDriverDelegate)

extension UpdateController: SPUStandardUserDriverDelegate {
    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    /// 예약된 확인에서 새 버전을 찾았을 때 Sparkle 창을 바로 띄울지.
    /// 앱을 막 켜서 사용자가 이 앱을 보고 있을 때(immediateFocus)만 바로 띄운다.
    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool) -> Bool {
        immediateFocus
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        let version = update.displayVersionString
        let userInitiated = state.userInitiated
        MainActor.assumeIsolated {
            self.revision += 1
            guard !userInitiated else { return }
            self.setPending(version)
            if !handleShowingUpdate {
                self.onGentleReminder?(version)
            }
        }
    }

    nonisolated func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        MainActor.assumeIsolated { self.setPending(nil) }
    }

    nonisolated func standardUserDriverWillFinishUpdateSession() {
        MainActor.assumeIsolated {
            self.setPending(nil)
            self.revision += 1
        }
    }
}
