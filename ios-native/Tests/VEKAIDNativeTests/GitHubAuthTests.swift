import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import VEKAIDNative

final class GitHubAuthTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let device = String(repeating: "a", count: 40)
    let token = "gho_" + String(repeating: "c", count: 36)

    func testMissingConfigurationAndHostileClientValuesFailClosed() throws {
        for value in [nil, "", "gho_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "https://evil.example/", "example-client-id"] {
            XCTAssertNil(GitHubAuthConfiguration(value))
        }
        let config = try XCTUnwrap(GitHubAuthConfiguration("Ov23liPublic01234567"))
        let challenge = GitHubAuthProtocol.challengeRequest(config)
        XCTAssertEqual(challenge.url?.absoluteString, "https://github.com/login/device/code")
        XCTAssertEqual(challenge.httpMethod, "POST")
        XCTAssertEqual(String(decoding: try XCTUnwrap(challenge.httpBody), as: UTF8.self),
                       "client_id=Ov23liPublic01234567&scope=")
        XCTAssertNil(challenge.value(forHTTPHeaderField: "Authorization"))
    }

    func testRealResponseContractRejectsRedirectHostInjectedCodeAndUnboundedTTL() throws {
        func data(uri: String, expires: Int = 900, code: String = "ABCD-1234") -> Data {
            Data("""
            {"device_code":"\(device)","user_code":"\(code)","verification_uri":"\(uri)","expires_in":\(expires),"interval":5}
            """.utf8)
        }
        let good = try GitHubAuthProtocol.parseChallenge(data(uri: "https://github.com/login/device"))
        let request = GitHubAuthProtocol.pollRequest(try XCTUnwrap(GitHubAuthConfiguration("Ov23liPublic01234567")), good)
        XCTAssertEqual(request.url?.absoluteString, "https://github.com/login/oauth/access_token")
        XCTAssertTrue(String(decoding: try XCTUnwrap(request.httpBody), as: UTF8.self)
            .contains("grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Adevice_code"))
        XCTAssertThrowsError(try GitHubAuthProtocol.parseChallenge(data(uri: "https://github.com.evil.example/login/device")))
        XCTAssertThrowsError(try GitHubAuthProtocol.parseChallenge(data(uri: good.verification_uri, expires: 901)))
        XCTAssertThrowsError(try GitHubAuthProtocol.parseChallenge(data(uri: good.verification_uri, code: "X-Z")))
    }

    func testOptionalExpiryAndNoScopesAreRequiredForReturnedCredential() throws {
        func response(_ scope: String) -> Data {
            Data("""
            {"access_token":"\(token)","token_type":"bearer","scope":"\(scope)","expires_in":60}
            """.utf8)
        }
        guard case .credential(let credential) = try GitHubAuthProtocol.parsePoll(response(""), now: now)
        else { return XCTFail("Expected a no-scope credential") }
        XCTAssertEqual(credential.expiresAt, now.addingTimeInterval(60))
        XCTAssertFalse(credential.valid(at: now.addingTimeInterval(60)))
        XCTAssertEqual(GitHubAuthProtocol.identityRequest(credential).url?.absoluteString, "https://api.github.com/user")
        XCTAssertThrowsError(try GitHubAuthProtocol.parsePoll(response("repo,user"), now: now)) {
            XCTAssertEqual($0 as? GitHubAuthError, .unexpectedPermissions)
        }
    }

    func testPendingBackoffDenialAndUnknownDataAreNotConnectedStates() throws {
        var schedule = GitHubAuthSchedule(minimum: 1)
        XCTAssertEqual(schedule.seconds, 5)
        schedule.slowDown()
        XCTAssertEqual(schedule.seconds, 10)
        schedule.backOff()
        XCTAssertEqual(schedule.seconds, 20)
        schedule.backOff(retryAfter: 65)
        XCTAssertEqual(schedule.seconds, 65)
        guard case .pending = try GitHubAuthProtocol.parsePoll(Data(#"{"error":"authorization_pending"}"#.utf8), now: now),
              case .slowdown = try GitHubAuthProtocol.parsePoll(Data(#"{"error":"slow_down"}"#.utf8), now: now)
        else { return XCTFail("Unexpected poll phase") }
        XCTAssertThrowsError(try GitHubAuthProtocol.parsePoll(Data(#"{"error":"access_denied"}"#.utf8), now: now)) {
            XCTAssertEqual($0 as? GitHubAuthError, .refused)
        }
    }

    func testIdentityRequiresValidatedAPIUserNotWebCallbackOrUnknownSchema() throws {
        XCTAssertEqual(try GitHubAuthProtocol.parseIdentity(Data(#"{"id":123,"login":"example-login"}"#.utf8)),
                       GitHubAuthIdentity(id: 123, login: "example-login"))
        for json in [#"{"id":0,"login":"example"}"#, #"{"id":23,"login":"bad/url"}"#,
                     #"{"message":"Bad credentials"}"#, #"{"id":23,"login":"-bad"}"#] {
            XCTAssertThrowsError(try GitHubAuthProtocol.parseIdentity(Data(json.utf8)))
        }
    }
    func testIdentityConfirmationCannotReviveAnExpiredOrRevokedSession() throws {
        let expiry = now.addingTimeInterval(1)
        let credential = GitHubAuthCredential(token: token, expiresAt: expiry)
        let payload = Data(#"{"id":123,"login":"example-login"}"#.utf8)
        XCTAssertEqual(try GitHubAuthProtocol.verifiedIdentity(status: 200, data: payload,
                                                               credential: credential, now: now).id, 123)
        for (status, received, expected) in [(200, expiry, GitHubAuthError.expired),
                                              (401, now, .unauthorized), (503, now, .unavailable)] {
            XCTAssertThrowsError(try GitHubAuthProtocol.verifiedIdentity(status: status, data: payload,
                                                                         credential: credential, now: received)) {
                XCTAssertEqual($0 as? GitHubAuthError, expected)
            }
        }
    }

}
