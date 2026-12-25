import Foundation
import Security

/// Yapay zekâ API anahtarlarının cihaz Keychain'indeki saklanması (sağlayıcı başına ayrı hesap).
/// Anahtar yalnızca bu cihazda, ilk kilit açıldıktan sonra erişilebilir; yedeğe ve başka cihaza gitmez.
enum ClaudeKeychain {
    private static let service = "com.toqdas.claude"

    private static func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    @discardableResult
    static func save(_ key: String, account: String = InsightProvider.claude.keychainAccount) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        delete(account: account)
        var query = baseQuery(account: account)
        query[kSecValueData as String] = Data(trimmed.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    static func load(account: String = InsightProvider.claude.keychainAccount) -> String? {
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8) else { return nil }
        return key
    }

    static func delete(account: String = InsightProvider.claude.keychainAccount) {
        SecItemDelete(baseQuery(account: account) as CFDictionary)
    }
}
