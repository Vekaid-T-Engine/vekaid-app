#if os(iOS)
import Foundation
import XCTest
@testable import VEKAIDNative

/// Actual host keychain. Only the HTTP responses are fixtures; no remote account is touched.
final class NativeEmailKeychainTests: XCTestCase {
    @MainActor
    func testRotatedSessionSurvivesFailedDeletionAndCannotDeleteAnotherIdentity() async throws {
        let suite = "vekaid.hosted.email." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let info = ["CFBundleIdentifier": try XCTUnwrap(Bundle.main.bundleIdentifier),
                    NativeEmailAuth.infoKey: String(repeating: "x", count: 32)]
        let session = NativeAccountSession(defaults: defaults, info: info)
        let answers = [
            (200, #"{"localId":"a","idToken":"i","refreshToken":"one"}"#),
            (200, #"{"users":[{"localId":"a","emailVerified":true}]}"#),
            (200, #"{"user_id":"b","id_token":"wrong","refresh_token":"other"}"#),
            (200, #"{"user_id":"a","id_token":"i2","refresh_token":"two"}"#),
            (503, "{}"),
            (200, #"{"user_id":"a","id_token":"i3","refresh_token":"three"}"#),
            (200, "{}")
        ]
        var requests: [URLRequest] = []
        session.testingTransport = { request in
            guard requests.count < answers.count else { throw URLError(.badServerResponse) }
            let (code, json) = answers[requests.count]
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!
            return (Data(json.utf8), response)
        }
        let opened = await session.signInWithEmail("host@example.invalid", password: "legacy", attachGuestData: false)
        XCTAssertTrue(opened)
        let id = try XCTUnwrap(session.account?.id)
        defer { NativeEmailSessionStore.remove(account: id) }
        XCTAssertEqual(NativeEmailSessionStore.read(account: id), "one")
        let mismatch = await session.deleteActiveAccount()
        XCTAssertFalse(mismatch)
        XCTAssertEqual(requests.count, 3)
        XCTAssertEqual(NativeEmailSessionStore.read(account: id), "one")
        let failed = await session.deleteActiveAccount()
        XCTAssertFalse(failed)
        XCTAssertEqual(session.account?.id, id)
        XCTAssertEqual(NativeEmailSessionStore.read(account: id), "two")
        let deleted = await session.deleteActiveAccount()
        XCTAssertTrue(deleted)
        XCTAssertEqual(requests.count, 7)
        XCTAssertEqual(requests.last?.url?.path, "/v1/accounts:delete")
        let retry = try XCTUnwrap(requests.dropLast().last?.httpBody)
        XCTAssertTrue(String(decoding: retry, as: UTF8.self).contains("refresh_token=two"))
        XCTAssertNil(NativeEmailSessionStore.read(account: id))
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest)
        XCTAssertTrue(NativeAccountRegistry.accounts(defaults).isEmpty)
    }
}
#endif
