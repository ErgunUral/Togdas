import Foundation
import Security

struct SessionTokens: Codable {
    let access: String
    let refresh: String?
    let expiresAt: Date
}

/// Oturum depolama arayüzü: `ToggAPI` testlerde Keychain'e dokunmayan
/// sahte depo ile kurulabilsin (test edilebilirlik invariant'ı: üretim
/// davranışı değişmez, yalnızca enjekte noktası açılır).
protocol SessionStoring {
    func load() throws -> SessionTokens?
    func save(_ tokens: SessionTokens) throws
    func clear() throws
}

struct SessionStore: SessionStoring {
    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.toqdas.ios.session",
         kSecAttrAccount as String: "togg-id"]
    }

    func load() throws -> SessionTokens? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw AppError.message("Keychain oturumu okunamadı (\(status)).")
        }
        return try JSONDecoder().decode(SessionTokens.self, from: data)
    }

    func save(_ tokens: SessionTokens) throws {
        let attributes: [String: Any] = [
            kSecValueData as String: try JSONEncoder().encode(tokens),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        // Erişilebilirlik özniteliği iOS'ta SecItemUpdate ile değişmeyebilir
        // (özellikle eski `WhenUnlocked` kayıtlarında). Önce güncelle; başarısızsa
        // sil+ekle ile AfterFirstUnlock altında yeniden oluştur.
        var status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status != errSecSuccess {
            _ = SecItemDelete(query as CFDictionary)
            status = SecItemAdd(query.merging(attributes) { _, new in new } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw AppError.message("Oturum kaydedilemedi (\(status)).") }
    }

    func clear() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AppError.message("Oturum silinemedi (\(status)).")
        }
    }
}
