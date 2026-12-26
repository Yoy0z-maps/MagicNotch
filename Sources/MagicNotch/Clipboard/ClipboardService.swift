import AppKit
import MagicNotchCore
import Observation

/// 클립보드 감시 + 히스토리 + 암호화 저장을 묶은 서비스 (앱 전체에 하나)
@MainActor
@Observable
final class ClipboardService {
    enum CaptureEvent {
        case saved(ClipboardItem)
        case skipped(CaptureFilter.SkipReason)
    }

    private(set) var items: [ClipboardItem] = []
    private(set) var tags: [UUID: [String]] = [:]
    private(set) var recognizedText: [UUID: String] = [:]
    /// 히스토리를 열 수 없었거나 저장이 꺼졌을 때 사용자에게 보여줄 안내
    private(set) var notice: String?
    private(set) var keyStorage: KeyStorage?
    private(set) var isPaused = false

    @ObservationIgnored var onCapture: ((CaptureEvent) -> Void)?

    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private var history = ClipboardHistory()
    @ObservationIgnored private var repository: ClipboardRepository?
    @ObservationIgnored private let ioQueue = DispatchQueue(label: "app.magicnotch.clipboard.io", qos: .utility)
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastChangeCount = 0
    /// 우리가 직접 쓴 내용은 다시 캡처하지 않는다
    @ObservationIgnored private var ownChangeCount: Int?
    @ObservationIgnored private var saveWork: DispatchWorkItem?
    @ObservationIgnored private let thumbnails = NSCache<NSUUID, NSImage>()
    @ObservationIgnored private var thumbnailsLoading: Set<UUID> = []
    /// 썸네일이 새로 준비되면 올라간다 (목록이 다시 그려지도록)
    private(set) var thumbnailRevision = 0
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private let screenshots = ScreenshotImporter()
    /// 스크린샷 가져오기를 켰는데 저장 폴더를 읽지 못했을 때 설정 화면에 보일 글
    private(set) var screenshotImportProblem: String?
    @ObservationIgnored private let keyProvider: EncryptionKeyProvider
    @ObservationIgnored private let directory: URL

    /// 평상시 확인 주기
    static let pollInterval: TimeInterval = 0.5

    init(
        settings: AppSettings,
        keyProvider: EncryptionKeyProvider = KeychainKeyProvider(),
        directory: URL = ClipboardRepository.defaultDirectory()
    ) {
        self.settings = settings
        self.keyProvider = keyProvider
        self.directory = directory
        thumbnails.countLimit = 120
    }

    // MARK: 시작 / 종료

    func start() {
        openRepository()
        lastChangeCount = NSPasteboard.general.changeCount

        let timer = Timer(timeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        // 앱이 바뀌는 순간 한 번 더 확인 → 복사한 앱을 정확히 기록
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(forName: NSWorkspace.didDeactivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { self?.poll(sourceApp: app) }
        })

        screenshots.onScreenshot = { [weak self] url in self?.importScreenshot(at: url) }
        updateScreenshotImport()
    }

    // MARK: macOS 스크린샷

    /// 설정이 바뀌면 부른다: 켜져 있으면 스크린샷 저장 폴더를 지켜본다
    func updateScreenshotImport() {
        if settings.importScreenshots {
            screenshots.start()
        } else {
            screenshots.stop()
        }
        screenshotImportProblem = settings.importScreenshots ? screenshots.problem : nil
    }

    /// 스크린샷 파일을 이미지 항목으로 넣는다. 다른 이미지 복사와 같은 길(필터·용량 제한·OCR·암호화 저장)을 지난다.
    func importScreenshot(at url: URL) {
        guard !isPaused else { return }
        Task { [weak self] in
            // 파일 읽기와 PNG 변환은 메인 스레드 밖에서
            let png: Data? = await Task.detached(priority: .utility) {
                guard let data = try? Data(contentsOf: url) else { return nil }
                if url.pathExtension.lowercased() == "png" { return data }
                return NSBitmapImageRep(data: data)?.representation(using: .png, properties: [:])
            }.value
            guard let self, let png else { return }
            // 개인 클립보드(이름 없는 임시 판)에 올려 읽는다. 사용자의 클립보드는 건드리지 않는다.
            let pasteboard = NSPasteboard.withUniqueName()
            defer { pasteboard.releaseGlobally() }
            pasteboard.clearContents()
            pasteboard.setData(png, forType: .png)
            pasteboard.setString(Self.screenshotSourceBundleID, forType: .init("org.nspasteboard.source"))
            self.capture(from: pasteboard, sourceApp: nil)
        }
    }

    /// 스크린샷 항목의 출처로 보일 앱 (macOS의 스크린샷 앱)
    static let screenshotSourceBundleID = "com.apple.screenshot.launcher"

    /// 종료 직전: 대기 중인 저장을 끝까지 수행
    func flush() {
        saveWork?.perform()
        saveWork = nil
        ioQueue.sync {}
    }

    func openRepository() {
        do {
            let loaded = try keyProvider.loadOrCreateKey()
            keyStorage = loaded.storage
            let repository = try ClipboardRepository(directory: directory, encryptor: Encryptor(key: loaded.key))
            self.repository = repository
            do {
                history = ClipboardHistory(items: try repository.loadHistory(), limit: settings.historyLimit)
            } catch RepositoryError.locked {
                let moved = try repository.quarantineAll()
                history = ClipboardHistory(limit: settings.historyLimit)
                notice = String(localized: "이전 히스토리를 이 Mac의 키로 열 수 없어 \(moved.lastPathComponent) 폴더로 옮겨 두고 새로 시작했습니다.")
            } catch RepositoryError.corrupted {
                let moved = try repository.quarantineAll(prefix: "damaged")
                history = ClipboardHistory(limit: settings.historyLimit)
                notice = String(localized: "이전 히스토리 파일이 손상되어 읽을 수 없습니다. 지우지 않고 \(moved.lastPathComponent) 폴더로 옮겨 두고 새로 시작했습니다.")
            }
            tags = repository.loadTags()
            recognizedText = repository.loadRecognizedText()
            repository.removeOrphanPayloads(keeping: Set(history.items.filter(\.hasPayload).map(\.id)))
        } catch {
            repository = nil
            notice = String(localized: "암호화 키를 키체인에서 가져오지 못해 히스토리를 디스크에 저장하지 않습니다. (\(error.localizedDescription))")
        }
        items = history.items
    }

    // MARK: 감지

    func setPaused(_ paused: Bool) {
        isPaused = paused
        lastChangeCount = NSPasteboard.general.changeCount
    }

    /// 다음 변경을 놓치지 않도록 0.1초 뒤에 한 번 더 확인
    func pollSoon() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    private func poll(sourceApp: NSRunningApplication? = nil) {
        let pasteboard = NSPasteboard.general
        let changeCount = pasteboard.changeCount
        guard changeCount != lastChangeCount else { return }
        lastChangeCount = changeCount
        guard !isPaused, changeCount != ownChangeCount else { return }
        capture(from: pasteboard, sourceApp: sourceApp ?? NSWorkspace.shared.frontmostApplication)
    }

    private func capture(from pasteboard: NSPasteboard, sourceApp: NSRunningApplication?) {
        let types = (pasteboard.types ?? []).map(\.rawValue)
        // nspasteboard.org 규약: 복사한 앱이 자기 번들 ID를 남길 수 있다
        let declaredSource = pasteboard.string(forType: .init("org.nspasteboard.source"))
        let bundleID = declaredSource?.isEmpty == false ? declaredSource : sourceApp?.bundleIdentifier
        let filter = settings.captureFilter

        if case .skip(let reason) = filter.preflight(types: types, sourceBundleID: bundleID) {
            onCapture?(.skipped(reason))
            return
        }
        guard let snapshot = PasteboardIO.read(pasteboard) else { return }
        let decision = filter.decision(types: types, sourceBundleID: bundleID, text: snapshot.text, byteSize: snapshot.byteSize)
        if case .skip(let reason) = decision {
            onCapture?(.skipped(reason))
            return
        }

        let appName = bundleID == sourceApp?.bundleIdentifier ? sourceApp?.localizedName : bundleID.flatMap(Self.appName(for:))
        let item = ClipboardItem(
            kind: snapshot.kind,
            text: snapshot.text,
            fileURLs: snapshot.fileURLs,
            hasPayload: !snapshot.payload.representations.isEmpty,
            contentHash: snapshot.contentHash,
            byteSize: snapshot.byteSize,
            imagePixelWidth: snapshot.imagePixelSize?.width,
            imagePixelHeight: snapshot.imagePixelSize?.height,
            sourceBundleID: bundleID,
            sourceAppName: appName
        )

        history.limit = settings.historyLimit
        switch history.insert(item) {
        case .inserted(let evicted):
            if item.hasPayload, let repository {
                let payload = snapshot.payload
                ioQueue.async { try? repository.savePayload(payload, for: item.id) }
            }
            removeSideData(for: evicted)
            if item.kind == .image, settings.ocrEnabled, let png = snapshot.imageData {
                recognize(png, for: item.id)
            }
            onCapture?(.saved(item))
        case .bumped(let existingID):
            if let existing = history.item(existingID) { onCapture?(.saved(existing)) }
        }
        items = history.items
        scheduleSave()
    }

    private static func appName(for bundleID: String) -> String? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    private func recognize(_ png: Data, for id: UUID) {
        Task { [weak self] in
            guard let text = await TextRecognizer.recognize(png), let self else { return }
            guard self.history.item(id) != nil else { return }
            self.recognizedText[id] = text
            self.scheduleSave()
        }
    }

    // MARK: 사용

    /// 항목을 클립보드에 올린다. `paste`가 true이고 권한이 있으면 앞 앱에 ⌘V까지 보낸다.
    func use(_ item: ClipboardItem, paste: Bool, plainTextOnly: Bool = false) {
        let payload = item.hasPayload ? (try? repository?.loadPayload(for: item.id)) ?? nil : nil
        let changeCount = PasteboardIO.write(item, payload: payload, plainTextOnly: plainTextOnly)
        ownChangeCount = changeCount
        lastChangeCount = changeCount
        history.markUsed(item.id)
        items = history.items
        scheduleSave()
        if paste, PasteSimulator.isTrusted {
            // 노치 패널이 키 상태를 내려놓을 시간을 준다
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                PasteSimulator.sendCommandV()
            }
        }
    }

    func togglePin(_ id: UUID) {
        history.update(id) { $0.isPinned.toggle() }
        commitChange()
    }

    func toggleFavorite(_ id: UUID) {
        history.update(id) { $0.isFavorite.toggle() }
        commitChange()
    }

    func setTags(_ newTags: [String], for id: UUID) {
        tags[id] = newTags.isEmpty ? nil : newTags
        scheduleSave()
    }

    func delete(_ id: UUID) {
        history.remove(id)
        removeSideData(for: [id])
        commitChange()
    }

    /// 고정·즐겨찾기를 제외하고 지운다
    func clearUnprotected() {
        removeSideData(for: history.clearUnprotected())
        commitChange()
    }

    /// 모든 데이터 삭제 (고정 포함)
    func wipeEverything() {
        history = ClipboardHistory(limit: settings.historyLimit)
        tags = [:]
        recognizedText = [:]
        thumbnails.removeAllObjects()
        saveWork?.cancel()
        if let repository { ioQueue.async { repository.wipe() } }
        items = []
    }

    func dismissNotice() { notice = nil }

    var dataDirectory: URL { repository?.directory ?? ClipboardRepository.defaultDirectory() }

    // MARK: 미리보기

    /// 목록용 작은 썸네일. 원본을 복호화·축소하는 일은 메인 스레드 밖에서 하고, 준비되면 다시 그린다.
    /// (원본 크기 그대로 디코딩하면 4K 스크린샷 하나에 수십 MB를 쓴다)
    func thumbnail(for item: ClipboardItem) -> NSImage? {
        guard item.kind == .image else { return nil }
        _ = thumbnailRevision
        let key = item.id as NSUUID
        if let cached = thumbnails.object(forKey: key) { return cached }
        guard let repository, !thumbnailsLoading.contains(item.id) else { return nil }
        thumbnailsLoading.insert(item.id)
        let id = item.id
        ioQueue.async { [weak self] in
            let data = (try? repository.loadPayload(for: id))?.data(for: NSPasteboard.PasteboardType.png.rawValue)
            let cgImage = data.flatMap { Self.downsample($0, maxPixelSize: 160) }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.thumbnailsLoading.remove(id)
                    if let cgImage {
                        let image = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
                        self.thumbnails.setObject(image, forKey: id as NSUUID)
                        self.thumbnailRevision += 1
                    }
                }
            }
        }
        return nil
    }

    private nonisolated static func downsample(_ data: Data, maxPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ] as CFDictionary)
    }

    var search: ClipboardSearch {
        ClipboardSearch(tags: tags, recognizedText: recognizedText)
    }

    func results(query: String, filter: ClipboardFilter) -> [ClipboardItem] {
        search.results(in: items, query: query, filter: filter)
    }

    // MARK: 저장

    private func commitChange() {
        history.limit = settings.historyLimit
        removeSideData(for: history.enforceLimit())
        items = history.items
        scheduleSave()
    }

    private func removeSideData(for ids: [UUID]) {
        guard !ids.isEmpty else { return }
        for id in ids {
            tags[id] = nil
            recognizedText[id] = nil
            thumbnails.removeObject(forKey: id as NSUUID)
        }
        if let repository {
            ioQueue.async { ids.forEach(repository.deletePayload(for:)) }
        }
    }

    private func scheduleSave() {
        saveWork?.cancel()
        guard let repository else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            let items = self.history.items
            let tags = self.tags
            let ocr = self.recognizedText
            self.ioQueue.async {
                do {
                    try repository.saveHistory(items)
                    try repository.saveTags(tags)
                    try repository.saveRecognizedText(ocr)
                } catch {
                    NSLog("Magic Notch: 클립보드 저장 실패 \(error)")
                }
            }
        }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }
}

#if DEBUG
extension ClipboardService {
    /// 스냅샷용 샘플 데이터 (디버그 빌드 전용)
    func insertSample(_ item: ClipboardItem, payload: ClipboardPayload? = nil, tags itemTags: [String] = [], ocr: String? = nil) {
        history.insert(item)
        if let payload, let repository { try? repository.savePayload(payload, for: item.id) }
        if !itemTags.isEmpty { tags[item.id] = itemTags }
        if let ocr { recognizedText[item.id] = ocr }
        items = history.items
    }
}
#endif
