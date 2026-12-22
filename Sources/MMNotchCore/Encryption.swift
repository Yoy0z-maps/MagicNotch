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

    public init(service: String = "app.mmnotch.clipboard", account: String = "history-key-v1") {
        self.service = service
        self.account = account
    }

    public func loadOrCreateKey() throws -> LoadedKey {
        if let data = try read(dataProtection: true) {
            return LoadedKey(key: SymmetricKey(data: data), storage: .dataProtectionKeychain, wasCreated: false)
        }
        if let data = try read(dataProtection: false) {
            return LoadedKey(key: SymmetricKey(data: data), storage: .legacyKeychain, wasCreated: false)
        }

        let key = SymmetricKey(size: .bits256)
        let raw = key.withUnsafeBytes { Data($0) }
        if (try? add(raw, dataProtection: true)) != nil {
            return LoadedKey(key: key, storage: .dataProtectionKeychain, wasCreated: true)
        }
        try add(raw, dataProtection: false)
        return LoadedKey(key: key, storage: .legacyKeychain, wasCreated: true)
    }

    private func baseQuery(dataProtection: Bool) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecUseDataProtectionKeychain: dataProtection,
        ]
    }

    private func read(dataProtection: Bool) throws -> Data? {
        var query = baseQuery(dataProtection: dataProtection)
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
        var query = baseQuery(dataProtection: dataProtection)
        query[kSecValueData] = data
        query[kSecAttrLabel] = "MMNotch 클립보드 암호화 키"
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
