import Foundation
import Security

/// The GitHub App user token and its refresh token: this device only, never synced or backed up,
/// readable only while the device is unlocked. Separate from the identity-only OAuth token.
struct GitHubAppKeychain {
    let clientID: String
    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.vekaid.app.github-app.v1",
         kSecAttrAccount as String: NativeAccounts.activeSpace().keychainAccount(clientID),
         kSecAttrSynchronizable as String: false]
    }

    func read() throws -> GitHubApp.Credential? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let result = SecItemCopyMatching(request as CFDictionary, &item)
        if result == errSecItemNotFound { return nil }
        guard result == errSecSuccess, let bytes = item as? Data, bytes.count <= 4_096,
              let credential = try? JSONDecoder().decode(GitHubApp.Credential.self, from: bytes)
        else { throw GitHubAuthError.protectedStorage }
        return credential
    }

    func store(_ credential: GitHubApp.Credential) throws {
        let bytes = try JSONEncoder().encode(credential)
        var record = query
        record[kSecValueData as String] = bytes
        record[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let result = SecItemAdd(record as CFDictionary, nil)
        if result == errSecDuplicateItem {
            guard SecItemUpdate(query as CFDictionary,
                                [kSecValueData as String: bytes,
                                 kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly] as CFDictionary)
                    == errSecSuccess else { throw GitHubAuthError.protectedStorage }
        } else if result != errSecSuccess {
            throw GitHubAuthError.protectedStorage
        }
    }

    func clear() throws {
        let result = SecItemDelete(query as CFDictionary)
        guard result == errSecSuccess || result == errSecItemNotFound else { throw GitHubAuthError.protectedStorage }
    }
}
