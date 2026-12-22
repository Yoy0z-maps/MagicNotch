import CryptoKit
import Foundation
import Security

public enum EncryptionError: Error, Equatable {
    /// 우리 형식(MMN1)이 아닌 파일
    case unrecognizedFormat
    /// 키가 다르거나 파일이 손상됨 (GCM 인증 실패)
    case authenticationFailed
}

/// AES-256-GCM 봉인/개봉.
///
/// 파일 형식: `"MMN1"` (4바이트) + nonce(12) + ciphertext + tag(16).
/// (앱 이름이 MMNotch였을 때 정한 표식이다. 이미 저장된 기록을 계속 읽도록 이름을 바꾼 뒤에도 그대로 둔다.)
/// 연관 데이터(AAD)로 파일의 용도("clipboard_history", "payload:<uuid>" 등)를 묶어서
/// 서로 다른 파일을 바꿔 끼워도 열리지 않게 한다.
public struct Encryptor: Sendable {
    public static let magic = Data("MMN1".utf8)

    private let key: SymmetricKey

    public init(key: SymmetricKey) {
        self.key = key
    }

    public func seal(_ plaintext: Data, context: String) throws -> Data {
        let box = try AES.GCM.seal(plaintext, using: key, authenticating: Data(context.utf8))
        guard let combined = box.combined else { throw EncryptionError.unrecognizedFormat }
        return Self.magic + combined
    }

    public func open(_ sealed: Data, context: String) throws -> Data {
        guard sealed.count > Self.magic.count + 28, sealed.prefix(Self.magic.count) == Self.magic else {
            throw EncryptionError.unrecognizedFormat
        }
        do {
            let box = try AES.GCM.SealedBox(combined: sealed.dropFirst(Self.magic.count))
            return try AES.GCM.open(box, using: key, authenticating: Data(context.utf8))
        } catch {
            throw EncryptionError.authenticationFailed
        }
    }
}

// MARK: - 키 보관

public enum KeyStorage: String, Sendable {
    /// Data Protection 키체인, 이 기기 전용 (기본 경로)
    case dataProtectionKeychain
    /// 파일 기반 로그인 키체인 (서명/권한이 없어 위 경로를 못 쓸 때)
    case legacyKeychain
    /// 테스트용
    case memory
}

public struct LoadedKey: Sendable {
    public let key: SymmetricKey
    public let storage: KeyStorage
    /// 이번 실행에서 새로 만든 키인지. 기존 암호화 파일이 있는데 true면 히스토리가 잠긴 것.
    public let wasCreated: Bool
}

public protocol EncryptionKeyProvider: Sendable {
    func loadOrCreateKey() throws -> LoadedKey
}

public struct KeychainError: Error, CustomStringConvertible {
    public let status: OSStatus
    public var description: String {
        let message = SecCopyErrorMessageString(status, nil) as String? ?? "unknown"
        return "Keychain error \(status): \(message)"
    }
}

/// 256비트 키를 macOS 키체인에 보관한다.
///
/// 주 경로는 Data Protection 키체인의 `AfterFirstUnlockThisDeviceOnly` 항목이라
/// 다른 Mac으로 옮겨지지 않는다(= 새 Mac에서는 히스토리를 열 수 없다).
/// 개발 빌드처럼 해당 키체인을 쓸 권한이 없으면 로그인 키체인으로 내려간다.
public struct KeychainKeyProvider: EncryptionKeyProvider {
    public let service: String
    public let account: String
    /// 예전 앱 이름(MMNotch)으로 저장된 키. 새 이름 항목이 없으면 여기서 읽어 새 이름으로 옮긴다.
    /// 다른 앱(옛 번들 ID)이 만든 항목이라 처음 한 번은 macOS가 키체인 접근 허용을 묻는다.
    public let legacyServices: [String]

    public init(
        service: String = "app.magicnotch.clipboard",
        account: String = "history-key-v1",
        legacyServices: [String] = ["app.mmnotch.clipboard"]
    ) {
        self.service = service
        self.account = account
        self.legacyServices = legacyServices
    }

    public func loadOrCreateKey() throws -> LoadedKey {
        if let data = try read(service: service, dataProtection: true) {
            return LoadedKey(key: SymmetricKey(data: data), storage: .dataProtectionKeychain, wasCreated: false)
        }
        if let data = try read(service: service, dataProtection: false) {
            return LoadedKey(key: SymmetricKey(data: data), storage: .legacyKeychain, wasCreated: false)
        }

        // 예전 이름의 키를 새 이름으로 옮긴다 (같은 키라 저장된 기록을 그대로 연다).
        // 사용자가 접근을 거부하면 오류를 던져, 새 키로 덮어쓰지 않고 다음 실행 때 다시 시도한다.
        for legacy in legacyServices {
            for dataProtection in [true, false] {
                if let data = try read(service: legacy, dataProtection: dataProtection) {
                    return LoadedKey(key: SymmetricKey(data: data), storage: try store(data), wasCreated: false)
                }
            }
        }

        let key = SymmetricKey(size: .bits256)
        let raw = key.withUnsafeBytes { Data($0) }
        return LoadedKey(key: key, storage: try store(raw), wasCreated: true)
    }

    /// Data Protection 키체인에 먼저, 안 되면 로그인 키체인에 저장
    private func store(_ raw: Data) throws -> KeyStorage {
        if (try? add(raw, dataProtection: true)) != nil {
            return .dataProtectionKeychain
        }
        try add(raw, dataProtection: false)
        return .legacyKeychain
    }

    private func baseQuery(service: String, dataProtection: Bool) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecUseDataProtectionKeychain: dataProtection,
        ]
    }

    private func read(service: String, dataProtection: Bool) throws -> Data? {
        var query = baseQuery(service: service, dataProtection: dataProtection)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess:
            guard let data = result as? Data, data.count == 32 else { return nil }
            return data
        case errSecItemNotFound, errSecMissingEntitlement, errSecNoSuchKeychain:
            return nil
        default:
            throw KeychainError(status: status)
        }
    }

    private func add(_ data: Data, dataProtection: Bool) throws {
        var query = baseQuery(service: service, dataProtection: dataProtection)
        query[kSecValueData] = data
        query[kSecAttrLabel] = String(localized: "Magic Notch 클립보드 암호화 키")
        query[kSecAttrSynchronizable] = false
        if dataProtection {
            query[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        }
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }
}

/// 테스트·미리보기용
public struct InMemoryKeyProvider: EncryptionKeyProvider {
    public let key: SymmetricKey
    public init(key: SymmetricKey = SymmetricKey(size: .bits256)) {
        self.key = key
    }
    public func loadOrCreateKey() throws -> LoadedKey {
        LoadedKey(key: key, storage: .memory, wasCreated: false)
    }
}

extension SHA256 {
    public static func hex(_ data: Data) -> String {
        hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
