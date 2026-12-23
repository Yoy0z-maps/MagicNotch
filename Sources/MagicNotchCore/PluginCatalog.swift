import CryptoKit
import Foundation

/// 설치할 수 있는 플러그인 목록 (GitHub 릴리스의 catalog.json)
public struct PluginCatalog: Codable, Equatable, Sendable {
    public var formatVersion: Int
    public var plugins: [Entry]

    public init(formatVersion: Int = 1, plugins: [Entry]) {
        self.formatVersion = formatVersion
        self.plugins = plugins
    }

    /// 이 앱에서 쓸 수 있는 항목만, 플러그인마다 가장 새 버전 하나씩 (목록 순서 유지).
    /// 목록에는 예전 앱을 위한 옛 버전이 새 버전과 함께 들어 있을 수 있다.
    public func compatibleEntries(appVersion: String, apiVersion: Int) -> [Entry] {
        var best: [String: Entry] = [:]
        var order: [String] = []
        for entry in plugins where entry.isCompatible(appVersion: appVersion, apiVersion: apiVersion) {
            if let current = best[entry.id] {
                if entry.isNewer(than: current) { best[entry.id] = entry }
            } else {
                best[entry.id] = entry
                order.append(entry.id)
            }
        }
        return order.compactMap { best[$0] }
    }

    public struct Entry: Codable, Equatable, Identifiable, Sendable {
        /// 플러그인 ID (Info.plist의 MNPluginID)
        public var id: String
        public var bundleIdentifier: String
        public var version: String
        /// 올라갈수록 새 버전 (CFBundleVersion)
        public var build: Int
        public var minimumAppVersion: String
        public var apiVersion: Int
        /// SF Symbol 이름
        public var symbol: String
        /// 언어 코드 → 이름 ("en", "ko", "zh-Hans" …)
        public var name: [String: String]
        public var summary: [String: String]
        /// 필요한 권한 (accessibility, screenRecording, microphone, camera, bluetooth)
        public var permissions: [String]
        /// 내려받을 zip
        public var url: URL
        public var length: Int
        public var sha256: String
        /// zip 파일의 Ed25519 서명 (base64). 앱 Info.plist의 SUPublicEDKey로 확인한다.
        public var edSignature: String

        // 스토어 소개 (1.0부터. 없어도 된다)
        /// 언어 코드 → 소개 글 (간단한 마크다운: **굵게**, `코드`, 줄머리 "- ")
        public var description: [String: String]?
        public var screenshots: [Screenshot]?
        public var author: String?
        /// "productivity", "files", "capture", "windows", "menubar", "fun" …
        public var categories: [String]?
        /// 검색에만 쓰는 낱말 (여러 언어)
        public var keywords: [String]?
        /// 이 플러그인이 여는 파일 확장자 ("다음으로 열기 → Magic Notch"를 받을 플러그인 찾기)
        public var fileExtensions: [String]?
        public var homepage: URL?

        public struct Screenshot: Codable, Equatable, Sendable {
            public var url: URL
            /// 언어 코드 → 설명
            public var caption: [String: String]?

            public init(url: URL, caption: [String: String]? = nil) {
                self.url = url
                self.caption = caption
            }

            public func localizedCaption(preferred: [String]) -> String? {
                caption.flatMap { Entry.pick($0, preferred: preferred) }
            }
        }

        public init(id: String, bundleIdentifier: String, version: String, build: Int, minimumAppVersion: String,
                    apiVersion: Int, symbol: String, name: [String: String], summary: [String: String],
                    permissions: [String], url: URL, length: Int, sha256: String, edSignature: String,
                    description: [String: String]? = nil, screenshots: [Screenshot]? = nil, author: String? = nil,
                    categories: [String]? = nil, keywords: [String]? = nil, fileExtensions: [String]? = nil,
                    homepage: URL? = nil) {
            self.id = id
            self.bundleIdentifier = bundleIdentifier
            self.version = version
            self.build = build
            self.minimumAppVersion = minimumAppVersion
            self.apiVersion = apiVersion
            self.symbol = symbol
            self.name = name
            self.summary = summary
            self.permissions = permissions
            self.url = url
            self.length = length
            self.sha256 = sha256
            self.edSignature = edSignature
            self.description = description
            self.screenshots = screenshots
            self.author = author
            self.categories = categories
            self.keywords = keywords
            self.fileExtensions = fileExtensions
            self.homepage = homepage
        }

        public func localizedDescription(preferred: [String]) -> String? {
            description.flatMap { Self.pick($0, preferred: preferred) }
        }

        /// 스토어 검색: 이름·요약·소개(모든 언어)·키워드·분류·확장자에 낱말이 모두 들어 있으면 맞는다.
        /// 대소문자·악센트·전각/반각을 무시한다.
        public func matches(_ query: String) -> Bool {
            let words = Self.fold(query).split(whereSeparator: \.isWhitespace)
            guard !words.isEmpty else { return true }
            var haystack = [id]
            haystack += name.values
            haystack += summary.values
            haystack += description?.values.map { $0 } ?? []
            haystack += keywords ?? []
            haystack += categories ?? []
            haystack += fileExtensions ?? []
            let text = Self.fold(haystack.joined(separator: " "))
            return words.allSatisfy { text.contains($0) }
        }

        static func fold(_ text: String) -> String {
            text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
                .precomposedStringWithCanonicalMapping
        }

        public func localizedName(preferred: [String]) -> String { Self.pick(name, preferred: preferred) ?? id }
        public func localizedSummary(preferred: [String]) -> String { Self.pick(summary, preferred: preferred) ?? "" }

        /// 이 앱 버전·API에서 쓸 수 있는지
        public func isCompatible(appVersion: String, apiVersion: Int) -> Bool {
            self.apiVersion == apiVersion && AppVersion.isVersion(appVersion, atLeast: minimumAppVersion)
        }

        /// 버전(같으면 빌드)이 더 높은지
        public func isNewer(than other: Entry) -> Bool {
            if version != other.version {
                return AppVersion.isVersion(version, atLeast: other.version)
            }
            return build > other.build
        }

        /// 선호 언어 순서대로 고른다. "zh-Hant-TW" → "zh-Hant" → "zh" 순으로 줄여 가며 찾고, 없으면 영어.
        public static func pick(_ map: [String: String], preferred: [String]) -> String? {
            for language in preferred {
                var parts = language.replacingOccurrences(of: "_", with: "-").split(separator: "-").map(String.init)
                while !parts.isEmpty {
                    if let value = map[parts.joined(separator: "-")] { return value }
                    parts.removeLast()
                }
            }
            return map["en"] ?? map.values.sorted().first
        }
    }
}

/// "1.2.10" 같은 버전 비교
public enum AppVersion {
    public static func isVersion(_ version: String, atLeast minimum: String) -> Bool {
        let a = components(version), b = components(minimum)
        for index in 0..<max(a.count, b.count) {
            let x = index < a.count ? a[index] : 0
            let y = index < b.count ? b[index] : 0
            if x != y { return x > y }
        }
        return true
    }

    private static func components(_ version: String) -> [Int] {
        version.split(separator: ".").map { Int($0.prefix { $0.isNumber }) ?? 0 }
    }
}

/// 내려받은 플러그인 zip 확인: 크기, SHA-256, Ed25519 서명
public enum PluginPackageVerifier {
    public enum Failure: Error, Equatable {
        case wrongLength(expected: Int, actual: Int)
        case wrongHash
        case badPublicKey
        case badSignature
    }

    public static func verify(_ data: Data, entry: PluginCatalog.Entry, publicKeyBase64: String) throws {
        guard data.count == entry.length else {
            throw Failure.wrongLength(expected: entry.length, actual: data.count)
        }
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == entry.sha256.lowercased() else { throw Failure.wrongHash }
        guard let keyData = Data(base64Encoded: publicKeyBase64),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData) else {
            throw Failure.badPublicKey
        }
        guard let signature = Data(base64Encoded: entry.edSignature),
              key.isValidSignature(signature, for: data) else {
            throw Failure.badSignature
        }
    }
}
