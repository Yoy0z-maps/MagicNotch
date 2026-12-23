import ConvertCore
import Foundation
import Observation

/// 결과 파일을 둘 곳
enum ConvertDestination: String, CaseIterable, Identifiable {
    case beside, downloads, ask
    var id: String { rawValue }
}

/// 동영상 해상도
enum VideoResolution: String, CaseIterable, Identifiable {
    case original, fullHD, hd
    var id: String { rawValue }
}

/// 파일 변환 설정 (UserDefaults 키는 "convert."으로 시작)
@MainActor
@Observable
final class ConvertSettings {
    /// 변환 창에 끌어 놓은 사진·동영상을 바꿀 형식
    var imageTarget: ConvertTarget { didSet { save(imageTarget.rawValue, "imageTarget") } }
    var videoTarget: ConvertTarget { didSet { save(videoTarget.rawValue, "videoTarget") } }
    /// JPG 품질 0.5...1
    var jpegQuality: Double { didSet { save(jpegQuality, "jpegQuality") } }
    /// 사진 긴 변 최대 픽셀 (0은 원본 크기)
    var maxImageSize: Int { didSet { save(maxImageSize, "maxImageSize") } }
    /// 사진의 위치 정보(GPS)를 뺀다
    var removeLocation: Bool { didSet { save(removeLocation, "removeLocation") } }
    var videoResolution: VideoResolution { didSet { save(videoResolution.rawValue, "videoResolution") } }
    var gifFPS: Int { didSet { save(gifFPS, "gifFPS") } }
    /// GIF 가로 픽셀
    var gifWidth: Int { didSet { save(gifWidth, "gifWidth") } }
    var destination: ConvertDestination { didSet { save(destination.rawValue, "destination") } }
    /// 끝나면 결과를 파일 트레이에 담는다
    var addToTray: Bool { didSet { save(addToTray, "addToTray") } }
    /// 끝나면 Finder에서 보여 준다
    var revealInFinder: Bool { didSet { save(revealInFinder, "revealInFinder") } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            "convert.imageTarget": ConvertTarget.jpg.rawValue, "convert.videoTarget": ConvertTarget.mp4.rawValue,
            "convert.jpegQuality": 0.85, "convert.maxImageSize": 0, "convert.removeLocation": true,
            "convert.videoResolution": VideoResolution.original.rawValue, "convert.gifFPS": 12, "convert.gifWidth": 640,
            "convert.destination": ConvertDestination.beside.rawValue, "convert.addToTray": true, "convert.revealInFinder": false,
        ])
        imageTarget = ConvertTarget(rawValue: defaults.string(forKey: "convert.imageTarget") ?? "") ?? .jpg
        videoTarget = ConvertTarget(rawValue: defaults.string(forKey: "convert.videoTarget") ?? "") ?? .mp4
        jpegQuality = min(1, max(0.5, defaults.double(forKey: "convert.jpegQuality")))
        maxImageSize = defaults.integer(forKey: "convert.maxImageSize")
        removeLocation = defaults.bool(forKey: "convert.removeLocation")
        videoResolution = VideoResolution(rawValue: defaults.string(forKey: "convert.videoResolution") ?? "") ?? .original
        gifFPS = max(5, defaults.integer(forKey: "convert.gifFPS"))
        gifWidth = max(240, defaults.integer(forKey: "convert.gifWidth"))
        destination = ConvertDestination(rawValue: defaults.string(forKey: "convert.destination") ?? "") ?? .beside
        addToTray = defaults.bool(forKey: "convert.addToTray")
        revealInFinder = defaults.bool(forKey: "convert.revealInFinder")
    }

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: "convert." + key)
    }
}

extension ConvertTarget {
    var title: String {
        switch self {
        case .jpg: "JPG"
        case .png: "PNG"
        case .mp4: "MP4"
        case .gif: "GIF"
        }
    }

    var subtitle: String {
        switch self {
        case .jpg: L("어디서나 열리는 사진")
        case .png: L("투명한 부분을 지키는 사진")
        case .mp4: L("H.264 · Windows·Android에서 재생")
        case .gif: L("소리 없는 움직이는 그림")
        }
    }

    var symbol: String {
        switch self {
        case .jpg, .png: "photo"
        case .mp4: "film"
        case .gif: "photo.stack"
        }
    }
}
