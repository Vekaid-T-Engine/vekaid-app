#if os(iOS)
import Foundation
import Security
import XCTest
@testable import VEKAIDNative

final class GitHubAuthKeychainTests: XCTestCase {
    func testSessionIsDeviceOnlyAndReopenAndDisconnectUseRealKeychain() throws {
        let clientID = "vekaid-sdk-test-" + UUID().uuidString
        let separateClient = "vekaid-sdk-test-" + UUID().uuidString
        let store = GitHubAuthKeychain(clientID: clientID)
        let other = GitHubAuthKeychain(clientID: separateClient)
        defer { try? store.clear(); try? other.clear() }
        XCTAssertNil(try store.read())
        let credential = GitHubAuthCredential(
            token: "fictional_session_for_keychain_test_1234",
            expiresAt: Date(timeIntervalSince1970: 1_900_000_000))
        try store.store(credential)

        let query = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.vekaid.app.github-identity.v1",
            kSecAttrAccount as String: clientID,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ] as [String: Any]
        var result: CFTypeRef?
        XCTAssertEqual(SecItemCopyMatching(query as CFDictionary, &result), errSecSuccess)
        let attributes = try XCTUnwrap(result as? [String: Any])
        XCTAssertEqual(attributes[kSecAttrAccessible as String] as? String, kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
        XCTAssertNotEqual(attributes[kSecAttrSynchronizable as String] as? Bool, true)

        let reopen = GitHubAuthKeychain(clientID: clientID)
        XCTAssertEqual(try reopen.read(), credential)
        XCTAssertNil(try other.read())
        try reopen.clear()
        XCTAssertNil(try store.read())
        try reopen.clear()
    }
}
#endif
