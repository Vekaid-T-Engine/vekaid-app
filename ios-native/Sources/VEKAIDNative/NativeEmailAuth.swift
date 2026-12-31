import Foundation
import Security

/// Passwords, authorization codes and tokens must never follow an HTTP redirect.
/// The user-facing Google authorization flow stays in the system browser.
final class NativeAuthHTTP: NSObject, URLSessionTaskDelegate {
    static let requestTimeout: TimeInterval = 20
    static let resourceTimeout: TimeInterval = 30

    static func configuration() -> URLSessionConfiguration {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = requestTimeout
        // The inactivity timer can reset as bytes arrive; cap the entire resource transfer too.
        config.timeoutIntervalForResource = resourceTimeout
        config.waitsForConnectivity = false
        return config
    }

    private static let session = URLSession(configuration: configuration(), delegate: NativeAuthHTTP(), delegateQueue: nil)

    static func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        try await session.data(for: request)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

/// Email accounts through Firebase Authentication's public REST API (Identity Toolkit), on the
/// free Spark plan. No SDK, no secret: the Web API key only identifies the project (the bundle header is not attestation), and every answer comes from Google's servers.
///
/// Real flows: sign-up, email verification, sign-in, password reset, session refresh, server-side
/// account deletion. Until `VEKAIDFirebaseWebAPIKey` is set in a build, the screens say the
/// service is not configured and nothing is sent. See COMMERCIAL-PREREQUISITES.md.
struct NativeEmailAuth {
    static let infoKey = "VEKAIDFirebaseWebAPIKey"
    static let base = URL(string: "https://identitytoolkit.googleapis.com/v1/")!
    static let tokenEndpoint = URL(string: "https://securetoken.googleapis.com/v1/token")!
    static let passwordLength = 15...4096

    enum Failure: Error, Equatable {
        case notConfigured, invalidEmail, weakPassword, emailExists, invalidCredentials
        case tooManyAttempts, userDisabled, userNotFound, notVerified, network, invalidResponse
    }

    struct Session: Equatable {
        let uid: String
        let idToken: String
        let refreshToken: String
    }

    /// The Firebase account exists as soon as `session` is returned, even when the first
    /// verification e-mail could not be delivered. The pending account stays recoverable:
    /// the person can resend the e-mail instead of being blocked by EMAIL_EXISTS.
    struct SignUpOutcome: Equatable {
        let session: Session
        let verificationFailure: Failure?
    }

    typealias Transport = (URLRequest) async throws -> (Data, URLResponse)

    private let bundleID: String
    let apiKey: String
    let transport: Transport

    init?(info: [String: Any] = Bundle.main.infoDictionary ?? [:],
          transport: @escaping Transport = NativeAuthHTTP.send) {
        guard let bundle = info["CFBundleIdentifier"] as? String, !bundle.isEmpty,
              bundle.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "-") }),
              let key = info[Self.infoKey] as? String,
              (20...100).contains(key.count), key.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }) else {
            return nil
        }
        bundleID = bundle
        apiKey = key
        self.transport = transport
    }

    // MARK: Validation (before anything leaves the device)

    static func isPlausibleEmail(_ email: String) -> Bool {
        let parts = email.split(separator: "@", omittingEmptySubsequences: false)
        guard email.count <= 254, parts.count == 2, !parts[0].isEmpty, parts[1].contains("."),
              !parts[1].hasPrefix("."), !parts[1].hasSuffix("."), !email.contains(where: \.isWhitespace) else { return false }
        return true
    }

    static func validate(email: String, password: String) throws {
        guard isPlausibleEmail(email) else { throw Failure.invalidEmail }
        guard passwordLength.contains(password.count) else { throw Failure.weakPassword }
    }

    // MARK: Requests

    private func post(_ url: URL, contentType: String) -> URLRequest {
        var parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        parts.queryItems = [URLQueryItem(name: "key", value: apiKey)]
        var request = URLRequest(url: parts.url!)
        request.httpMethod = "POST"
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue(bundleID, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        request.timeoutInterval = NativeAuthHTTP.requestTimeout
        return request
    }

    func request(_ method: String, _ body: [String: Any]) -> URLRequest {
        var request = post(Self.base.appendingPathComponent("accounts:" + method), contentType: "application/json")
        if method == "sendOobCode" {
            let preferred = UserDefaults.standard.string(forKey: NativeShellLocale.preferenceKey) ?? ""
            let locale = NativeShellLocale.resolve(preferred, systemIdentifier: Locale.current.identifier)
            request.setValue(locale.identifier, forHTTPHeaderField: "X-Firebase-Locale")
        }
        request.httpBody = try? JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
        return request
    }

    // MARK: Flows

    /// Creates the Firebase user and sends the verification email. The VEKAID account is opened
    /// only once the address is verified (`verifiedUID`).
    func signUp(email: String, password: String) async throws -> SignUpOutcome {
        try Self.validate(email: email, password: password)
        let session = try Self.session(try await send("signUp", ["email": email, "password": password, "returnSecureToken": true]))
        do {
            _ = try await send("sendOobCode", ["requestType": "VERIFY_EMAIL", "idToken": session.idToken])
            return SignUpOutcome(session: session, verificationFailure: nil)
        } catch let failure as Failure {
            return SignUpOutcome(session: session, verificationFailure: failure)
        } catch {
            return SignUpOutcome(session: session, verificationFailure: .network)
        }
    }

    func signIn(email: String, password: String) async throws -> Session {
        guard Self.isPlausibleEmail(email), !password.isEmpty else { throw Failure.invalidCredentials }
        return try Self.session(try await send("signInWithPassword", ["email": email, "password": password, "returnSecureToken": true]))
    }

    /// The uid once Google reports the address as verified; `notVerified` otherwise.
    func verifiedUID(_ session: Session) async throws -> String {
        let data = try await send("lookup", ["idToken": session.idToken])
        guard let users = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["users"] as? [[String: Any]],
              let user = users.first, let uid = user["localId"] as? String, uid == session.uid else {
            throw Failure.invalidResponse
        }
        guard user["emailVerified"] as? Bool == true else { throw Failure.notVerified }
        return uid
    }

    /// Returns the single verification code from this project's HTTPS action link, or nil.
    /// The pasted link is never browsed, logged or sent anywhere: only its code is exchanged.
    func verificationCode(from input: String) -> String? {
        guard input.count <= 8192,
              let link = URLComponents(string: input.trimmingCharacters(in: .whitespacesAndNewlines)),
              link.scheme?.lowercased() == "https",
              link.host?.lowercased() == "vekaid-3c84f.firebaseapp.com",
              link.path == "/__/auth/action", link.user == nil, link.password == nil,
              link.port == nil || link.port == 443,
              let query = link.queryItems,
              query.filter({ $0.name == "mode" }).count == 1,
              query.first(where: { $0.name == "mode" })?.value == "verifyEmail",
              query.filter({ $0.name == "oobCode" }).count == 1,
              let code = query.first(where: { $0.name == "oobCode" })?.value,
              (1...2048).contains(code.count), !code.contains(where: \.isWhitespace) else { return nil }
        let keys = query.filter { $0.name == "apiKey" }
        guard keys.isEmpty || (keys.count == 1 && keys[0].value == apiKey) else { return nil }
        return code
    }

    /// Accept only this Firebase project's HTTPS verification links; never browse or log the code.
    func applyVerificationLink(_ input: String, session: Session) async throws {
        guard let code = verificationCode(from: input) else { throw Failure.notVerified }
        // Consume a single-use link only for a valid, still unverified session.
        do {
            _ = try await verifiedUID(session)
            return
        } catch Failure.notVerified {
            // Expected for a pending account. Other lookup failures propagate.
        }
        let response = try await send("update", ["oobCode": code])
        guard let json = try? JSONSerialization.jsonObject(with: response) as? [String: Any],
              json["localId"] as? String == session.uid else { throw Failure.notVerified }
        _ = try await verifiedUID(session)
    }

    func resendVerification(_ session: Session) async throws {
        _ = try await send("sendOobCode", ["requestType": "VERIFY_EMAIL", "idToken": session.idToken])
    }

    /// Always reports success to the user, whether or not the address has an account
    /// (no account enumeration); network errors still surface.
    func sendPasswordReset(email: String) async throws {
        guard Self.isPlausibleEmail(email) else { throw Failure.invalidEmail }
        do { _ = try await send("sendOobCode", ["requestType": "PASSWORD_RESET", "email": email]) }
        catch Failure.invalidCredentials { return }
    }

    /// A fresh ID token from the stored refresh token (Secure Token API).
    func refresh(_ refreshToken: String) async throws -> Session {
        var request = post(Self.tokenEndpoint, contentType: "application/x-www-form-urlencoded")
        var form = URLComponents()
        form.queryItems = [URLQueryItem(name: "grant_type", value: "refresh_token"), URLQueryItem(name: "refresh_token", value: refreshToken)]
        request.httpBody = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        let data = try await exchange(request)
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let uid = object["user_id"] as? String, let id = object["id_token"] as? String,
              let next = object["refresh_token"] as? String,
              !uid.isEmpty, uid.count <= 128, !id.isEmpty, !next.isEmpty else { throw Failure.invalidResponse }
        return Session(uid: uid, idToken: id, refreshToken: next)
    }

    /// Deletes the Firebase user (App Review 5.1.1(v): deletion, not only on the device).
    func deleteUser(_ session: Session) async throws {
        _ = try await send("delete", ["idToken": session.idToken])
    }

    // MARK: Plumbing

    private func send(_ method: String, _ body: [String: Any]) async throws -> Data {
        try await exchange(request(method, body))
    }

    private func exchange(_ request: URLRequest) async throws -> Data {
        let data: Data, response: URLResponse
        do { (data, response) = try await transport(request) } catch { throw Failure.network }
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw Failure.invalidResponse }
        guard (200..<300).contains(status) else { throw Self.failure(data) }
        return data
    }

    static func session(_ data: Data) throws -> Session {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let uid = object["localId"] as? String, !uid.isEmpty, uid.count <= 128,
              let id = object["idToken"] as? String, let refresh = object["refreshToken"] as? String,
              !id.isEmpty, !refresh.isEmpty else {
            throw Failure.invalidResponse
        }
        return Session(uid: uid, idToken: id, refreshToken: refresh)
    }

    /// Identity Toolkit error codes → what the user can act on. Sign-in errors are merged so the
    /// screen never says whether an address has an account.
    static func failure(_ data: Data) -> Failure {
        let message = ((try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["error"] as? [String: Any])?["message"] as? String ?? ""
        let code = message.split(whereSeparator: { $0 == ":" || $0.isWhitespace }).first.map(String.init) ?? message
        switch code {
        case "EMAIL_EXISTS": return .emailExists
        case "INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND", "INVALID_PASSWORD", "TOKEN_EXPIRED", "INVALID_ID_TOKEN": return .invalidCredentials
        case "WEAK_PASSWORD", "PASSWORD_DOES_NOT_MEET_REQUIREMENTS", "PASSWORD_TOO_LONG": return .weakPassword
        case "INVALID_EMAIL", "MISSING_EMAIL": return .invalidEmail
        case "TOO_MANY_ATTEMPTS_TRY_LATER": return .tooManyAttempts
        case "USER_DISABLED": return .userDisabled
        // Secure Token answers USER_NOT_FOUND after the Firebase user was already deleted.
        case "USER_NOT_FOUND": return .userNotFound
        case "EXPIRED_OOB_CODE", "INVALID_OOB_CODE": return .notVerified
        default: return .invalidResponse
        }
    }
}

/// The email session's refresh token, in the keychain of the account's own space: device-only,
/// removed with the account (NativeAccountRegistry.delete removes the space's keychain items).
enum NativeEmailSessionStore {
    static let service = "com.vekaid.app.email-session"

    static func save(_ refreshToken: String, account: UUID) -> Bool {
        let name = NativeAccounts.Space.account(account).keychainAccount("email-session")
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service, kSecAttrAccount as String: name]
        let value = Data(refreshToken.utf8)
        // Keep the existing credential intact when the keychain refuses a rotation.
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: value] as CFDictionary)
        guard status == errSecItemNotFound else { return status == errSecSuccess }
        var item = query
        item[kSecValueData as String] = value
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func read(account: UUID) -> String? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                                    kSecAttrAccount as String: NativeAccounts.Space.account(account).keychainAccount("email-session"),
                                    kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func remove(account: UUID) {
        SecItemDelete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                       kSecAttrAccount as String: NativeAccounts.Space.account(account).keychainAccount("email-session")] as CFDictionary)
    }
}
