import Foundation
import Security

/// API Key 安全存储。明文 key 仅在此 actor 内部出现。
actor KeychainStore {
    static let shared = KeychainStore()

    private let service = "com.tenx.voxai.apikeys"

    /// 保存 API Key，返回引用 ref。
    /// 如果 ref 已存在则更新（upsert 语义）。
    func save(_ secret: String, for providerID: UUID) throws -> String {
        let ref = "apikey-\(providerID.uuidString)"
        let data = Data(secret.utf8)

        // 先尝试 update
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: ref
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // 尝试 update
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return ref
        }

        // 不存在则 add
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw VoxAIError.invalidConfiguration("Keychain save failed (OSStatus \(addStatus))")
            }
            return ref
        }

        // 其他错误
        throw VoxAIError.invalidConfiguration("Keychain update failed (OSStatus \(updateStatus))")
    }

    /// 读取 API Key。
    func read(ref: String) throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: ref,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess else {
            if status == errSecItemNotFound {
                throw VoxAIError.apiKeyMissing
            }
            throw VoxAIError.invalidConfiguration("Keychain read failed (OSStatus \(status))")
        }

        guard let data = result as? Data, let secret = String(data: data, encoding: .utf8) else {
            throw VoxAIError.apiKeyMissing
        }

        return secret
    }

    /// 删除 API Key。
    func delete(ref: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: ref
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status != errSecSuccess && status != errSecItemNotFound {
            throw VoxAIError.invalidConfiguration("Keychain delete failed (OSStatus \(status))")
        }
    }

    /// 替换 API Key（保留 ref）。
    func replace(_ secret: String, ref: String) throws {
        let data = Data(secret.utf8)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: ref
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data
        ]

        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        guard status == errSecSuccess else {
            if status == errSecItemNotFound {
                throw VoxAIError.apiKeyMissing
            }
            throw VoxAIError.invalidConfiguration("Keychain replace failed (OSStatus \(status))")
        }
    }
}
