import XCTest
@testable import VEKAIDNative

/// Email accounts (Firebase Authentication REST): requests, Google's answers and error mapping,
/// with a recorded test transport; the account opens only once Google reports the address verified.
@MainActor
final class NativeEmailAuthTests: XCTestCase {
    private let key = "AIzaTestKeyForVekaidUnitTests000000"

    private var info: [String: Any] {
        [NativeEmailAuth.infoKey: key, "CFBundleIdentifier": "com.example.resigned"]
    }

    private final class Recorder {
        var requests: [URLRequest] = []
        var answers: [(Int, String)] = []
        func send(_ request: URLRequest) throws -> (Data, URLResponse) {
            requests.append(request)
            let (status, body) = answers.removeFirst()
            return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
        }
        func body(_ index: Int) -> [String: Any] {
            (try? JSONSerialization.jsonObject(with: requests[index].httpBody ?? Data()) as? [String: Any]) ?? [:]
        }
    }

    private func auth(_ recorder: Recorder) -> NativeEmailAuth {
        NativeEmailAuth(info: info) { try recorder.send($0) }!
    }

    private func isolatedDefaults() -> UserDefaults {
        let name = "vekaid.email.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    func testAuthenticationTransportHasAnAbsoluteResourceTimeout() {
        let config = NativeAuthHTTP.configuration()
        XCTAssertEqual(config.timeoutIntervalForRequest, 20)
        XCTAssertEqual(config.timeoutIntervalForResource, 30)
        XCTAssertFalse(config.waitsForConnectivity)
        let request = NativeEmailAuth(info: info)!.request("lookup", ["idToken": "fixture"])
        XCTAssertEqual(request.timeoutInterval, 20)
    }

    func testCredentialsAreNeverForwardedOnHTTPRedirect() throws {
        let endpoint = NativeEmailAuth.tokenEndpoint
        let response = try XCTUnwrap(HTTPURLResponse(url: endpoint, statusCode: 307, httpVersion: nil, headerFields: nil))
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        var called = false
        NativeAuthHTTP().urlSession(session, task: session.dataTask(with: endpoint),
                                    willPerformHTTPRedirection: response,
                                    newRequest: URLRequest(url: URL(string: "https://example.invalid/")!)) { next in
            XCTAssertNil(next)
            called = true
        }
        XCTAssertTrue(called)
    }

    func testNotConfiguredMeansNothingIsSent() {
        XCTAssertNil(NativeEmailAuth(info: [:]))
        XCTAssertNil(NativeEmailAuth(info: [NativeEmailAuth.infoKey: key]))
        XCTAssertNil(NativeEmailAuth(info: [NativeEmailAuth.infoKey: key, "CFBundleIdentifier": "bad\nbundle"]))
        XCTAssertNil(NativeEmailAuth(info: ["CFBundleIdentifier": "com.example", NativeEmailAuth.infoKey: "short"]))
        XCTAssertNil(NativeEmailAuth(info: ["CFBundleIdentifier": "com.example", NativeEmailAuth.infoKey: "has spaces in the key value 1234"]))
        XCTAssertFalse(NativeAccounts.availableProviders([:]).contains(.email))
        XCTAssertTrue(NativeAccounts.availableProviders(info).contains(.email))
    }

    func testInputIsValidatedOnTheDevice() {
        XCTAssertThrowsError(try NativeEmailAuth.validate(email: "not-an-email", password: "longenough")) {
            XCTAssertEqual($0 as? NativeEmailAuth.Failure, .invalidEmail)
        }
        XCTAssertThrowsError(try NativeEmailAuth.validate(email: "a@b.co", password: "1234567")) {
            XCTAssertEqual($0 as? NativeEmailAuth.Failure, .weakPassword)
        }
        for count in [14, 4097] {
            XCTAssertThrowsError(try NativeEmailAuth.validate(email: "a@b.co", password: String(repeating: "a", count: count)))
        }
        for count in [15, 4096] {
            XCTAssertNoThrow(try NativeEmailAuth.validate(email: "a@b.co", password: String(repeating: "a", count: count)))
        }
        for bad in ["@b.co", "a@", "a@b", "a b@c.de", "a@.co", "a@co."] { XCTAssertFalse(NativeEmailAuth.isPlausibleEmail(bad), bad) }
    }

    func testSignUpSendsVerificationAndTheAccountWaitsForGoogleToConfirmIt() async throws {
        let recorder = Recorder()
        recorder.answers = [
            (200, #"{"localId":"uid-123","idToken":"id-1","refreshToken":"rt-1"}"#),
            (200, #"{"email":"a@b.co"}"#),
            (200, #"{"users":[{"localId":"uid-123","emailVerified":false}]}"#),
            (200, #"{"users":[{"localId":"uid-123","emailVerified":true}]}"#)
        ]
        let defaults = isolatedDefaults()
        let session = NativeAccountSession(defaults: defaults, info: info)
        session.testingTransport = { try recorder.send($0) }

        await session.signUpWithEmail("a@b.co", password: " correct horse 🐴 ")
        XCTAssertEqual(recorder.requests[0].url?.host, "identitytoolkit.googleapis.com")
        XCTAssertEqual(recorder.requests[0].url?.path, "/v1/accounts:signUp")
        XCTAssertEqual(URLComponents(url: recorder.requests[0].url!, resolvingAgainstBaseURL: false)?.queryItems?.first?.value, key)
        XCTAssertEqual(recorder.body(0)["password"] as? String, " correct horse 🐴 ")
        XCTAssertEqual(recorder.body(1)["requestType"] as? String, "VERIFY_EMAIL")
        XCTAssertNotNil(session.pendingVerification)
        XCTAssertNil(session.account, "No account before the address is verified")

        let early = await session.confirmVerification(attachGuestData: false)
        XCTAssertFalse(early)
        XCTAssertEqual(session.emailFailure, .notVerified)
        XCTAssertNil(session.account)

        let verified = await session.confirmVerification(attachGuestData: false)
        XCTAssertTrue(verified)
        XCTAssertEqual(session.account?.links.first?.provider, .email)
        XCTAssertEqual(session.account?.links.first?.subject, "uid-123", "The subject is Google's uid, never the address")
        XCTAssertNil(session.pendingVerification)
        session.signOut()
        XCTAssertNil(session.account)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest)
        XCTAssertFalse(String(data: try JSONEncoder().encode(NativeAccountRegistry.accounts(defaults)), encoding: .utf8)!.contains("a@b.co"),
                       "The address is not stored in the account registry")
    }

    func testSignUpKeepsThePendingAccountWhenTheFirstVerificationEmailFails() async {
        let recorder = Recorder()
        recorder.answers = [
            (200, #"{"localId":"uid-9","idToken":"id-9","refreshToken":"rt-9"}"#),
            (500, #"{"error":{"message":"INTERNAL"}}"#),
            (200, "{}")
        ]
        let session = NativeAccountSession(defaults: isolatedDefaults(), info: info)
        session.testingTransport = { try recorder.send($0) }
        await session.signUpWithEmail("new@b.co", password: "correct horse battery")
        XCTAssertEqual(session.pendingVerification?.uid, "uid-9")
        XCTAssertEqual(session.verificationAddress, "new@b.co")
        XCTAssertEqual(session.emailFailure, .invalidResponse)
        XCTAssertNil(session.verificationResendAfter, "A failed delivery can be retried without waiting")
        await session.resendVerification()
        XCTAssertEqual(recorder.requests.count, 3)
        XCTAssertEqual(recorder.body(2)["requestType"] as? String, "VERIFY_EMAIL")
        XCTAssertEqual(recorder.body(2)["idToken"] as? String, "id-9")
        XCTAssertNil(session.emailFailure)
        XCTAssertNotNil(session.verificationResendAfter)
        XCTAssertNil(session.account, "The account still opens only after verification")
    }

    func testVerificationLinkAcceptsOnlyThisProjectActionLink() {
        let client = auth(Recorder())
        let base = "https://vekaid-3c84f.firebaseapp.com/__/auth/action?mode=verifyEmail&oobCode=abc123"
        XCTAssertEqual(client.verificationCode(from: base), "abc123")
        XCTAssertEqual(client.verificationCode(from: base + "&apiKey=\(key)&lang=fr"), "abc123")
        XCTAssertEqual(client.verificationCode(from: "https://VEKAID-3C84F.FIREBASEAPP.COM/__/auth/action?mode=verifyEmail&oobCode=abc123"), "abc123")
        XCTAssertEqual(client.verificationCode(from: "https://vekaid-3c84f.firebaseapp.com:443/__/auth/action?mode=verifyEmail&oobCode=abc123"), "abc123")
        for rejected in [
            "http://vekaid-3c84f.firebaseapp.com/__/auth/action?mode=verifyEmail&oobCode=abc123",
            "https://evil.example/__/auth/action?mode=verifyEmail&oobCode=abc123",
            "https://user@vekaid-3c84f.firebaseapp.com/__/auth/action?mode=verifyEmail&oobCode=abc123",
            "https://vekaid-3c84f.firebaseapp.com/other?mode=verifyEmail&oobCode=abc123",
            "https://vekaid-3c84f.firebaseapp.com:8443/__/auth/action?mode=verifyEmail&oobCode=abc123",
            base + "&oobCode=second",
            base.replacingOccurrences(of: "verifyEmail", with: "resetPassword"),
            base + "&apiKey=another-key-000000000000",
            base + "&apiKey=\(key)&apiKey=\(key)",
            base + "&apiKey",
            "https://vekaid-3c84f.firebaseapp.com/__/auth/action?mode=verifyEmail&oobCode=abc%20123"
        ] {
            XCTAssertNil(client.verificationCode(from: rejected), rejected)
        }
    }

    func testDeletionResumesLocallyWhenFirebaseAlreadyDeletedTheUser() async throws {
        let defaults = isolatedDefaults()
        let account = try NativeAccountRegistry.signIn(provider: .email, subject: "uid-gone", attachGuestData: false, defaults: defaults)
        defaults.set(true, forKey: NativeAccountSession.serverDeletedKey(account.id))
        let session = NativeAccountSession(defaults: defaults, info: info)
        XCTAssertEqual(session.account?.id, account.id)
        let removed = await session.deleteActiveAccount()
        XCTAssertTrue(removed)
        XCTAssertNil(session.account)
        XCTAssertTrue(NativeAccountRegistry.accounts(defaults).isEmpty)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest)
        XCTAssertFalse(defaults.bool(forKey: NativeAccountSession.serverDeletedKey(account.id)))
    }

    func testDeletionRecoversWhenFirebaseAlreadyRemovedTheUserBeforeTheMarkerWasSaved() async throws {
        let defaults = isolatedDefaults()
        let account = try NativeAccountRegistry.signIn(provider: .email, subject: "uid-removed", attachGuestData: false, defaults: defaults)
        XCTAssertEqual(NativeAccountSession.serverDeletedKey(account.id).contains(account.id.uuidString.lowercased()), true)
        let recorder = Recorder()
        recorder.answers = [(400, #"{"error":{"message":"USER_NOT_FOUND"}}"#)]
        let session = NativeAccountSession(defaults: defaults, info: info)
        session.testingTransport = { try recorder.send($0) }
        session.emailSessionRead = { _ in "stale-refresh-token" }
        session.emailSessionSave = { _, _ in true }
        session.emailSessionRemove = { _ in }

        let removed = await session.deleteActiveAccount()

        XCTAssertTrue(removed)
        XCTAssertEqual(recorder.requests.count, 1, "No delete call after USER_NOT_FOUND on refresh")
        XCTAssertEqual(recorder.requests[0].url?.host, "securetoken.googleapis.com")
        XCTAssertNil(session.account)
        XCTAssertTrue(NativeAccountRegistry.accounts(defaults).isEmpty)
        XCTAssertFalse(defaults.bool(forKey: NativeAccountSession.serverDeletedKey(account.id)))
    }

    func testVerificationRollsBackWhenTheRefreshTokenCannotBeStored() async throws {
        let recorder = Recorder()
        recorder.answers = [
            (200, #"{"localId":"uid-rollback","idToken":"id-1","refreshToken":"rt-1"}"#),
            (200, #"{"email":"rollback@b.co"}"#),
            (200, #"{"users":[{"localId":"uid-rollback","emailVerified":true}]}"#)
        ]
        let defaults = isolatedDefaults()
        let session = NativeAccountSession(defaults: defaults, info: info)
        session.testingTransport = { try recorder.send($0) }
        session.emailSessionSave = { _, _ in false }

        await session.signUpWithEmail("rollback@b.co", password: "correct horse battery")
        let opened = await session.confirmVerification(attachGuestData: false)

        XCTAssertFalse(opened)
        XCTAssertNil(session.account)
        XCTAssertEqual(session.phase, .failed)
        XCTAssertEqual(session.emailFailure, .invalidResponse)
        XCTAssertTrue(try NativeAccountRegistry.load(defaults).isEmpty)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest)
    }

    func testGoogleErrorsMapToWhatTheUserCanDoWithoutRevealingAccounts() {
        func code(_ message: String) -> NativeEmailAuth.Failure {
            NativeEmailAuth.failure(Data(#"{"error":{"message":"\#(message)"}}"#.utf8))
        }
        XCTAssertEqual(code("PASSWORD_DOES_NOT_MEET_REQUIREMENTS: policy"), .weakPassword)
        XCTAssertEqual(code("PASSWORD_TOO_LONG"), .weakPassword)
        XCTAssertEqual(code("EMAIL_EXISTS"), .emailExists)
        XCTAssertEqual(code("INVALID_LOGIN_CREDENTIALS"), .invalidCredentials)
        XCTAssertEqual(code("EMAIL_NOT_FOUND"), .invalidCredentials, "Same message as a wrong password")
        XCTAssertEqual(code("INVALID_PASSWORD"), .invalidCredentials)
        XCTAssertEqual(code("WEAK_PASSWORD : Password should be at least 6 characters"), .weakPassword)
        XCTAssertEqual(code("TOO_MANY_ATTEMPTS_TRY_LATER : Access disabled"), .tooManyAttempts)
        XCTAssertEqual(code("USER_DISABLED"), .userDisabled)
        XCTAssertEqual(code("USER_NOT_FOUND"), .userNotFound)
        XCTAssertEqual(code("EXPIRED_OOB_CODE"), .notVerified)
        XCTAssertEqual(code("INVALID_OOB_CODE"), .notVerified)
        XCTAssertEqual(code("SOMETHING_NEW"), .invalidResponse)
    }

    func testVerificationResendUsesPendingIdentityAndReportsThrottling() async {
        let recorder = Recorder()
        recorder.answers = [
            (200, #"{"localId":"u","idToken":"i","refreshToken":"r"}"#),
            (200, #"{"users":[{"localId":"u","emailVerified":false}]}"#),
            (400, #"{"error":{"message":"TOO_MANY_ATTEMPTS_TRY_LATER"}}"#),
            (200, "{}"),
            (400, #"{"error":{"message":"INVALID_LOGIN_CREDENTIALS"}}"#)
        ]
        let session = NativeAccountSession(defaults: isolatedDefaults(), info: info)
        session.testingTransport = { try recorder.send($0) }
        _ = await session.signInWithEmail("a@b.co", password: "legacy", attachGuestData: false)
        XCTAssertEqual(session.emailFailure, .notVerified)
        await session.resendVerification()
        XCTAssertEqual(session.emailFailure, .tooManyAttempts)
        XCTAssertEqual(recorder.body(2)["idToken"] as? String, "i")
        XCTAssertEqual(recorder.body(2)["requestType"] as? String, "VERIFY_EMAIL")
        await session.resendVerification()
        XCTAssertNil(session.emailFailure)
        XCTAssertNil(session.account)
        XCTAssertNotNil(session.verificationResendAfter)
        XCTAssertEqual(session.verificationAddress, "a@b.co")
        await session.resendVerification()
        XCTAssertEqual(recorder.requests.count, 4, "Cooldown prevents duplicate mail requests")
        _ = await session.signInWithEmail("other@b.co", password: "legacy", attachGuestData: false)
        XCTAssertNil(session.pendingVerification)
        XCTAssertNil(session.verificationAddress)
        XCTAssertNil(session.verificationResendAfter)
        await session.resendVerification()
        XCTAssertEqual(recorder.requests.count, 5)
    }

    func testPasswordResetNeverTellsWhetherTheAddressHasAnAccount() async throws {
        let recorder = Recorder()
        recorder.answers = [(400, #"{"error":{"message":"EMAIL_NOT_FOUND"}}"#), (200, "{}")]
        let auth = auth(recorder)
        try await auth.sendPasswordReset(email: "nobody@b.co")
        try await auth.sendPasswordReset(email: "a@b.co")
        XCTAssertEqual(recorder.body(1)["requestType"] as? String, "PASSWORD_RESET")
    }

    func testANetworkFailureIsReportedAndOpensNothing() async {
        let defaults = isolatedDefaults()
        let session = NativeAccountSession(defaults: defaults, info: info)
        session.testingTransport = { _ in throw URLError(.notConnectedToInternet) }
        let opened = await session.signInWithEmail("a@b.co", password: "whatever1", attachGuestData: false)
        XCTAssertFalse(opened)
        XCTAssertEqual(session.emailFailure, .network)
        XCTAssertNil(session.account)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest)
    }

    func testExistingPasswordRefreshAndDeletionUseEffectiveBundle() async throws {
        let recorder = Recorder()
        recorder.answers = [
            (200, #"{"localId":"u","idToken":"i","refreshToken":"a+b&c"}"#),
            (200, #"{"user_id":"u","id_token":"next","refresh_token":"rotated"}"#),
            (200, "{}")
        ]
        let client = auth(recorder)
        let session = try await client.signIn(email: "a@b.co", password: "legacy")
        let renewed = try await client.refresh(session.refreshToken)
        XCTAssertEqual(renewed.refreshToken, "rotated")
        try await client.deleteUser(renewed)
        for request in recorder.requests {
            XCTAssertEqual(request.value(forHTTPHeaderField: "X-Ios-Bundle-Identifier"), "com.example.resigned")
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.timeoutInterval, 20)
        }
        let token = recorder.requests[1]
        XCTAssertEqual(token.url?.host, "securetoken.googleapis.com")
        XCTAssertEqual(token.url?.path, "/v1/token")
        XCTAssertEqual(token.value(forHTTPHeaderField: "Content-Type"), "application/x-www-form-urlencoded")
        XCTAssertEqual(String(data: try XCTUnwrap(token.httpBody), encoding: .utf8), "grant_type=refresh_token&refresh_token=a%2Bb%26c")
        XCTAssertEqual(recorder.requests[2].url?.path, "/v1/accounts:delete")
        XCTAssertEqual(recorder.requests[2].value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(recorder.body(2)["idToken"] as? String, "next")
    }
}
