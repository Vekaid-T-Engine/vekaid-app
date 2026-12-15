import XCTest
@testable import VEKAIDNative

/// Email accounts (Firebase Authentication REST): requests, Google's answers and error mapping,
/// with a recorded test transport; the account opens only once Google reports the address verified.
@MainActor
final class NativeEmailAuthTests: XCTestCase {
    private let key = "AIzaTestKeyForVekaidUnitTests000000"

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
        NativeEmailAuth(info: [NativeEmailAuth.infoKey: key]) { try recorder.send($0) }!
    }

    private func isolatedDefaults() -> UserDefaults {
        let name = "vekaid.email.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    func testNotConfiguredMeansNothingIsSent() {
        XCTAssertNil(NativeEmailAuth(info: [:]))
        XCTAssertNil(NativeEmailAuth(info: [NativeEmailAuth.infoKey: "short"]))
        XCTAssertNil(NativeEmailAuth(info: [NativeEmailAuth.infoKey: "has spaces in the key value 1234"]))
        XCTAssertFalse(NativeAccounts.availableProviders([:]).contains(.email))
        XCTAssertTrue(NativeAccounts.availableProviders([NativeEmailAuth.infoKey: key]).contains(.email))
    }

    /// NIST SP 800-63B §5.1.1.2: at least 8 characters; addresses are checked before sending.
    func testInputIsValidatedOnTheDevice() {
        XCTAssertThrowsError(try NativeEmailAuth.validate(email: "not-an-email", password: "longenough")) {
            XCTAssertEqual($0 as? NativeEmailAuth.Failure, .invalidEmail)
        }
        XCTAssertThrowsError(try NativeEmailAuth.validate(email: "a@b.co", password: "1234567")) {
            XCTAssertEqual($0 as? NativeEmailAuth.Failure, .weakPassword)
        }
        XCTAssertNoThrow(try NativeEmailAuth.validate(email: "a@b.co", password: "12345678"))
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
        let session = NativeAccountSession(defaults: defaults, info: [NativeEmailAuth.infoKey: key])
        session.testingTransport = { try recorder.send($0) }

        await session.signUpWithEmail("a@b.co", password: "correct horse")
        XCTAssertEqual(recorder.requests[0].url?.host, "identitytoolkit.googleapis.com")
        XCTAssertEqual(recorder.requests[0].url?.path, "/v1/accounts:signUp")
        XCTAssertEqual(URLComponents(url: recorder.requests[0].url!, resolvingAgainstBaseURL: false)?.queryItems?.first?.value, key)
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
        XCTAssertFalse(String(data: try JSONEncoder().encode(NativeAccountRegistry.accounts(defaults)), encoding: .utf8)!.contains("a@b.co"),
                       "The address is not stored in the account registry")
    }

    func testGoogleErrorsMapToWhatTheUserCanDoWithoutRevealingAccounts() {
        func code(_ message: String) -> NativeEmailAuth.Failure {
            NativeEmailAuth.failure(Data(#"{"error":{"message":"\#(message)"}}"#.utf8))
        }
        XCTAssertEqual(code("EMAIL_EXISTS"), .emailExists)
        XCTAssertEqual(code("INVALID_LOGIN_CREDENTIALS"), .invalidCredentials)
        XCTAssertEqual(code("EMAIL_NOT_FOUND"), .invalidCredentials, "Same message as a wrong password")
        XCTAssertEqual(code("INVALID_PASSWORD"), .invalidCredentials)
        XCTAssertEqual(code("WEAK_PASSWORD : Password should be at least 6 characters"), .weakPassword)
        XCTAssertEqual(code("TOO_MANY_ATTEMPTS_TRY_LATER : Access disabled"), .tooManyAttempts)
        XCTAssertEqual(code("USER_DISABLED"), .userDisabled)
        XCTAssertEqual(code("SOMETHING_NEW"), .invalidResponse)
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
        let session = NativeAccountSession(defaults: defaults, info: [NativeEmailAuth.infoKey: key])
        session.testingTransport = { _ in throw URLError(.notConnectedToInternet) }
        let opened = await session.signInWithEmail("a@b.co", password: "whatever1", attachGuestData: false)
        XCTAssertFalse(opened)
        XCTAssertEqual(session.emailFailure, .network)
        XCTAssertNil(session.account)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest)
    }
}
