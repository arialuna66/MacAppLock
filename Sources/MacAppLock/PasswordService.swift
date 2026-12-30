import CryptoKit
import Foundation
import Security

protocol SecretStore {
    func read() throws -> Data?
    func save(_ data: Data) throws
    func delete() throws
}

struct KeychainSecretStore: SecretStore {
    enum KeychainError: Error, Equatable, LocalizedError {
        case unexpectedStatus(OSStatus)

        var errorDescription: String? {
            "密码存储失败，请稍后重试。"
        }
    }

    private let service: String
    private let account: String

    init(service: String = "MacAppLock", account: String = "passwordHash") {
        self.service = service
        self.account = account
    }

    func read() throws -> Data? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }

        return result as? Data
    }

    func save(_ data: Data) throws {
        try delete()

        var query = baseQuery
        query[kSecValueData as String] = data
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    func delete() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}

struct PasswordService {
    enum PasswordError: Error, Equatable, LocalizedError {
        case emptyPassword

        var errorDescription: String? {
            "密码不能为空。"
        }
    }

    private let secretStore: SecretStore

    init(secretStore: SecretStore = KeychainSecretStore()) {
        self.secretStore = CachedSecretStore(store: secretStore)
    }

    func hasPassword() throws -> Bool {
        try secretStore.read() != nil
    }

    @MainActor
    func changePassword(to password: String, current: String, confirmOwner: () async -> Bool) async throws -> Bool {
        if try hasPassword() {
            guard try verify(current) else { return false }
        } else {
            guard await confirmOwner(), try !hasPassword() else { return false }
        }
        try setPassword(password)
        return true
    }

    func setPassword(_ password: String) throws {
        guard !password.isEmpty else {
            throw PasswordError.emptyPassword
        }

        try secretStore.save(Self.hash(password))
    }

    func verify(_ password: String) throws -> Bool {
        guard let savedHash = try secretStore.read() else {
            return false
        }

        return savedHash == Self.hash(password)
    }

    private static func hash(_ password: String) -> Data {
        Data(SHA256.hash(data: Data(password.utf8)))
    }
}
