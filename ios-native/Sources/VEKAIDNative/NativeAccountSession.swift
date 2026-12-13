import AuthenticationServices
import CryptoKit
import Foundation
import Security
#if canImport(UIKit)
import UIKit
#endif

/// The accounts created on this device. An account exists only after a real provider sign-in
/// (Apple or Google) returned a stable subject; nothing here creates an account on its own.
///
/// What is real today, without any server: the VEKAID account, its provider link, its own data
/// space (see `NativeAccounts`), sign-out and deletion on this device. What needs the owner
/// (ACCOUNTS-ARCHITECTURE-DECISION.md §9–10, COMMERCIAL-PREREQUISITES.md): the Apple entitlement,
/// a Google client ID, and a sync service. Until then the providers are not offered as active.
enum NativeAccountRegistry {
    static let storageKey = "vekaid.native.accounts.v1"

    static func accounts(_ defaults: UserDefaults = .standard) -> [NativeAccounts.Account] {
        guard let data = defaults.data(forKey: storageKey),
              let list = try? JSONDecoder().decode([NativeAccounts.Account].self, from: data) else { return [] }
        return list
    }

    private static func store(_ list: [NativeAccounts.Account], _ defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(list) { defaults.set(data, forKey: storageKey) }
    }

    /// The account open on this device, if any.
    static func active(_ defaults: UserDefaults = .standard) -> NativeAccounts.Account? {
        guard case .account(let id) = NativeAccounts.activeSpace(defaults) else { return nil }
        return accounts(defaults).first { $0.id == id }
    }

    /// Opens the account linked to this provider subject, creating it on first sign-in.
    /// With `attachGuestData`, a new account starts with a verified copy of the guest data; the
    /// guest data itself is never moved, overwritten or deleted.
    @discardableResult
    static func signIn(provider: NativeAccounts.Provider, subject: String, attachGuestData: Bool,
                       defaults: UserDefaults = .standard, now: Date = .now) throws -> NativeAccounts.Account {
        let subject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !subject.isEmpty, subject.count <= 255 else { throw NativeAccounts.Failure.verificationFailed }
        var list = accounts(defaults)
        let account: NativeAccounts.Account
        if let found = list.first(where: { $0.links.contains { $0.provider == provider && $0.subject == subject } }) {
            account = found
        } else {
            account = NativeAccounts.Account(
                id: UUID(), links: [.init(provider: provider, subject: subject, linkedAt: now)], createdAt: now)
            if attachGuestData { _ = try NativeAccounts.copyGuest(into: account.id, defaults: defaults) }
            list.append(account)
            store(list, defaults)
        }
        defaults.set(account.id.uuidString, forKey: NativeAccounts.activeSpaceKey)
        return account
    }

    /// Closes the account on this device: the guest space opens again, the account's data stays.
    static func signOut(_ defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: NativeAccounts.activeSpaceKey)
    }

    /// Deletes an account and everything stored in its space on this device: its `UserDefaults`
    /// keys, its folders and its keychain items. The guest space is never touched.
    /// Throws when a folder could not be removed; the registry entry is then kept so the user
    /// can retry, and nothing of the guest space has been changed.
    static func delete(_ id: UUID, defaults: UserDefaults = .standard, supportRoot: URL? = nil) throws {
        let space = NativeAccounts.Space.account(id)
        let prefix = space.key("")
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            defaults.removeObject(forKey: key)
        }
        let root = try supportRoot ?? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let folders = (try? FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        for folder in folders {
            let target = space.directory(folder)
            if FileManager.default.fileExists(atPath: target.path) {
                try FileManager.default.removeItem(at: target)
            }
        }
        deleteKeychainItems(prefix: space.keychainAccount(""))
        if NativeAccounts.activeSpace(defaults) == space { signOut(defaults) }
        store(accounts(defaults).filter { $0.id != id }, defaults)
    }

    /// Generic-password items whose account attribute belongs to the deleted space.
    private static func deleteKeychainItems(prefix: String) {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecReturnAttributes as String: true,
                                    kSecMatchLimit as String: kSecMatchLimitAll]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let items = result as? [[String: Any]] else { return }
        for item in items {
            guard let account = item[kSecAttrAccount as String] as? String, account.hasPrefix(prefix) else { continue }
            var match: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                        kSecAttrAccount as String: account]
            if let service = item[kSecAttrService as String] as? String { match[kSecAttrService as String] = service }
            SecItemDelete(match as CFDictionary)
        }
    }
}

/// Google sign-in for an installed app: OAuth 2.0 authorization code with PKCE in the system
/// browser sheet (`ASWebAuthenticationSession`), as Google documents for iOS clients. No SDK and no
/// client secret. Only the `openid` scope is asked: VEKAID keeps the stable `sub`, discards the
/// tokens, and never reads the e-mail address or the profile.
struct NativeGoogleOAuth: Equatable {
    static let authorizationEndpoint = URL(string: "https://accounts.google.com/o/oauth2/v2/auth")!
    static let tokenEndpoint = URL(string: "https://oauth2.googleapis.com/token")!
    static let userInfoEndpoint = URL(string: "https://openidconnect.googleapis.com/v1/userinfo")!

    enum Failure: Error, Equatable { case invalidClientID, stateMismatch, missingCode, denied, invalidResponse }

    let clientID: String

    /// Google iOS client IDs end in `.apps.googleusercontent.com`; anything else is refused.
    init(clientID: String) throws {
        let value = clientID.trimmingCharacters(in: .whitespacesAndNewlines)
        let suffix = ".apps.googleusercontent.com"
        let head = value.hasSuffix(suffix) ? String(value.dropLast(suffix.count)) : ""
        guard !head.isEmpty, head.count <= 128,
              head.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }) else {
            throw Failure.invalidClientID
        }
        self.clientID = value
    }

    /// The reversed client ID, which Google registers as the redirect scheme of an iOS client.
    var redirectScheme: String { clientID.split(separator: ".").reversed().joined(separator: ".") }
    var redirectURI: String { redirectScheme + ":/oauthredirect" }

    static func makeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        precondition(status == errSecSuccess, "No secure random bytes")
        return base64URL(Data(bytes))
    }

    /// RFC 7636 S256: BASE64URL(SHA256(ASCII(verifier))), without padding.
    static func challenge(for verifier: String) -> String {
        base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
    }

    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    func authorizationURL(verifier: String, state: String) -> URL {
        var parts = URLComponents(url: Self.authorizationEndpoint, resolvingAgainstBaseURL: false)!
        parts.queryItems = [
            .init(name: "client_id", value: clientID),
            .init(name: "redirect_uri", value: redirectURI),
            .init(name: "response_type", value: "code"),
            .init(name: "scope", value: "openid"),
            .init(name: "code_challenge", value: Self.challenge(for: verifier)),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state", value: state)
        ]
        return parts.url!
    }

    /// The code from the redirect, only when the state matches the one this app sent.
    func code(from callback: URL, expectedState: String) throws -> String {
        guard callback.scheme == redirectScheme,
              let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems else {
            throw Failure.invalidResponse
        }
        if items.contains(where: { $0.name == "error" }) { throw Failure.denied }
        guard items.first(where: { $0.name == "state" })?.value == expectedState else { throw Failure.stateMismatch }
        guard let code = items.first(where: { $0.name == "code" })?.value, !code.isEmpty else { throw Failure.missingCode }
        return code
    }

    func tokenRequest(code: String, verifier: String) -> URLRequest {
        var request = URLRequest(url: Self.tokenEndpoint)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = [
            .init(name: "client_id", value: clientID),
            .init(name: "code", value: code),
            .init(name: "code_verifier", value: verifier),
            .init(name: "grant_type", value: "authorization_code"),
            .init(name: "redirect_uri", value: redirectURI)
        ]
        // URLComponents leaves "+" unescaped, which a form body would read as a space.
        request.httpBody = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        return request
    }

    static func accessToken(from data: Data) throws -> String {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let token = object["access_token"] as? String, !token.isEmpty else { throw Failure.invalidResponse }
        return token
    }

    /// The subject Google itself returns for the token, so no ID-token signature check is needed here.
    static func subject(from userInfo: Data) throws -> String {
        guard let object = try? JSONSerialization.jsonObject(with: userInfo) as? [String: Any],
              let subject = object["sub"] as? String, !subject.isEmpty, subject.count <= 255 else {
            throw Failure.invalidResponse
        }
        return subject
    }
}

/// Drives the sign-in screens. Every state it shows comes from a real provider answer.
@MainActor
final class NativeAccountSession: ObservableObject {
    enum Phase: Equatable { case idle, working, failed }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var account: NativeAccounts.Account?
    let available: [NativeAccounts.Provider]
    private let defaults: UserDefaults
    private let info: [String: Any]
    private var webSession: ASWebAuthenticationSession?
    private var webAnchor: NativeWebAuthAnchor?

    init(defaults: UserDefaults = .standard, info: [String: Any] = Bundle.main.infoDictionary ?? [:]) {
        self.defaults = defaults
        self.info = info
        available = NativeAccounts.availableProviders(info)
        account = NativeAccountRegistry.active(defaults)
    }

    func isAvailable(_ provider: NativeAccounts.Provider) -> Bool { available.contains(provider) }

    /// Sign in with Apple: only the stable user identifier is kept; no name or e-mail is requested.
    func completeApple(_ result: Result<ASAuthorization, Error>, attachGuestData: Bool) -> Bool {
        guard case .success(let authorization) = result,
              let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            phase = .failed
            return false
        }
        return open(.apple, subject: credential.user, attachGuestData: attachGuestData)
    }

    func signInWithGoogle(attachGuestData: Bool) async -> Bool {
        guard isAvailable(.google), let raw = info[NativeAccounts.Provider.google.configurationKey] as? String,
              let google = try? NativeGoogleOAuth(clientID: raw) else {
            phase = .failed
            return false
        }
        phase = .working
        let verifier = NativeGoogleOAuth.makeVerifier()
        let state = NativeGoogleOAuth.makeVerifier()
        do {
            let callback = try await authenticate(google.authorizationURL(verifier: verifier, state: state),
                                                  scheme: google.redirectScheme)
            let code = try google.code(from: callback, expectedState: state)
            let (tokenData, tokenResponse) = try await URLSession.shared.data(for: google.tokenRequest(code: code, verifier: verifier))
            guard (tokenResponse as? HTTPURLResponse)?.statusCode == 200 else { throw NativeGoogleOAuth.Failure.invalidResponse }
            let accessToken = try NativeGoogleOAuth.accessToken(from: tokenData)
            var request = URLRequest(url: NativeGoogleOAuth.userInfoEndpoint)
            request.setValue("Bearer " + accessToken, forHTTPHeaderField: "Authorization")
            let (userData, userResponse) = try await URLSession.shared.data(for: request)
            guard (userResponse as? HTTPURLResponse)?.statusCode == 200 else { throw NativeGoogleOAuth.Failure.invalidResponse }
            let subject = try NativeGoogleOAuth.subject(from: userData)
            return open(.google, subject: subject, attachGuestData: attachGuestData)
        } catch {
            phase = .failed
            return false
        }
    }

    func signOut() {
        NativeAccountRegistry.signOut(defaults)
        account = nil
        phase = .idle
    }

    func deleteActiveAccount() -> Bool {
        guard let id = account?.id else { return false }
        do {
            try NativeAccountRegistry.delete(id, defaults: defaults)
            account = nil
            phase = .idle
            return true
        } catch {
            phase = .failed
            return false
        }
    }

    private func open(_ provider: NativeAccounts.Provider, subject: String, attachGuestData: Bool) -> Bool {
        do {
            account = try NativeAccountRegistry.signIn(provider: provider, subject: subject,
                                                       attachGuestData: attachGuestData, defaults: defaults)
            phase = .idle
            return true
        } catch {
            phase = .failed
            return false
        }
    }

    private static func keyWindow() -> ASPresentationAnchor {
        #if canImport(UIKit)
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? ASPresentationAnchor()
        #else
        ASPresentationAnchor()
        #endif
    }

    private func authenticate(_ url: URL, scheme: String) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: scheme) { callback, error in
                if let callback { continuation.resume(returning: callback) }
                else { continuation.resume(throwing: error ?? NativeGoogleOAuth.Failure.denied) }
            }
            let anchor = NativeWebAuthAnchor(Self.keyWindow())
            session.presentationContextProvider = anchor
            webAnchor = anchor
            session.prefersEphemeralWebBrowserSession = true
            webSession = session
            if !session.start() { continuation.resume(throwing: NativeGoogleOAuth.Failure.denied) }
        }
    }
}

/// Presents the Google sheet over the app's key window, captured on the main actor before start.
private final class NativeWebAuthAnchor: NSObject, ASWebAuthenticationPresentationContextProviding {
    private let anchor: ASPresentationAnchor
    init(_ anchor: ASPresentationAnchor) { self.anchor = anchor }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { anchor }
}
