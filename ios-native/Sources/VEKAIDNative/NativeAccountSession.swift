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

    enum StorageFailure: Error, Equatable { case unreadableRegistry }

    /// Distinguishes an absent registry (first launch) from a registry that exists but cannot
    /// be decoded. Writes and destructive flows use this strict reader so unreadable account
    /// data is never mistaken for an empty list and overwritten.
    static func load(_ defaults: UserDefaults = .standard) throws -> [NativeAccounts.Account] {
        guard let stored = defaults.object(forKey: storageKey) else { return [] }
        guard let data = stored as? Data else { throw StorageFailure.unreadableRegistry }
        do { return try JSONDecoder().decode([NativeAccounts.Account].self, from: data) }
        catch { throw StorageFailure.unreadableRegistry }
    }

    /// Read-only view for display. Empty only when absent or unreadable; never use it to
    /// decide that an account does not exist.
    static func accounts(_ defaults: UserDefaults = .standard) -> [NativeAccounts.Account] {
        (try? load(defaults)) ?? []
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
        var list = try load(defaults)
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
    /// Throws when a folder could not be moved aside; the registry entry and the account's
    /// preferences are then kept so the user can retry, and nothing of the guest space has
    /// been changed.
    static func delete(_ id: UUID, defaults: UserDefaults = .standard, supportRoot: URL? = nil) throws {
        // Refuse before touching any preference, folder or keychain item when the registry
        // cannot be read: otherwise the remaining accounts would be silently erased.
        let remaining = try load(defaults).filter { $0.id != id }
        let space = NativeAccounts.Space.account(id)
        let prefix = space.key("")
        let root = try supportRoot ?? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        // An unreadable root must not be interpreted as a successful empty inventory.
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isSymbolicLinkKey]
        let folders = try FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: Array(keys)).filter { child in
                let values = try child.resourceValues(forKeys: keys)
                return values.isDirectory == true && values.isSymbolicLink == false
            }
        // Move every account folder aside first. If any move fails, put the others back and
        // leave the account (and its preferences) intact so a later attempt can retry safely.
        let staged = try NativeAccountFolderStaging.stage(folders.map { space.directory($0) })
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            defaults.removeObject(forKey: key)
        }
        deleteKeychainItems(prefix: space.keychainAccount(""))
        if NativeAccounts.activeSpace(defaults) == space { signOut(defaults) }
        store(remaining, defaults)
        // The account is gone from every lookup; only its staged folders remain to be reclaimed.
        NativeAccountFolderStaging.remove(staged)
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
        guard var parts = URLComponents(url: callback, resolvingAgainstBaseURL: false),
              let items = parts.queryItems else { throw Failure.invalidResponse }
        parts.query = nil
        guard parts.string == redirectURI, !expectedState.isEmpty,
              items.filter({ $0.name == "state" }).count == 1,
              items.filter({ $0.name == "code" }).count <= 1 else {
            throw Failure.invalidResponse
        }
        guard items.first(where: { $0.name == "state" })?.value == expectedState else { throw Failure.stateMismatch }
        if items.contains(where: { $0.name == "error" }) { throw Failure.denied }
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
    /// Keychain access is replaceable in tests only; the app always uses NativeEmailSessionStore.
    var emailSessionSave: (String, UUID) -> Bool = NativeEmailSessionStore.save
    var emailSessionRead: (UUID) -> String? = NativeEmailSessionStore.read
    var emailSessionRemove: (UUID) -> Void = NativeEmailSessionStore.remove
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
        defer {
            webSession = nil
            webAnchor = nil
        }
        let verifier = NativeGoogleOAuth.makeVerifier()
        let state = NativeGoogleOAuth.makeVerifier()
        do {
            let callback = try await authenticate(google.authorizationURL(verifier: verifier, state: state),
                                                  scheme: google.redirectScheme)
            let code = try google.code(from: callback, expectedState: state)
            let (tokenData, tokenResponse) = try await NativeAuthHTTP.send(google.tokenRequest(code: code, verifier: verifier))
            guard (tokenResponse as? HTTPURLResponse)?.statusCode == 200 else { throw NativeGoogleOAuth.Failure.invalidResponse }
            let accessToken = try NativeGoogleOAuth.accessToken(from: tokenData)
            var request = URLRequest(url: NativeGoogleOAuth.userInfoEndpoint)
            request.setValue("Bearer " + accessToken, forHTTPHeaderField: "Authorization")
            let (userData, userResponse) = try await NativeAuthHTTP.send(request)
            guard (userResponse as? HTTPURLResponse)?.statusCode == 200 else { throw NativeGoogleOAuth.Failure.invalidResponse }
            let subject = try NativeGoogleOAuth.subject(from: userData)
            return open(.google, subject: subject, attachGuestData: attachGuestData)
        } catch {
            phase = .failed
            return false
        }
    }

    // MARK: Email (Firebase Authentication)

    /// An email sign-up waiting for the address to be verified; nothing is opened before that.
    @Published private(set) var pendingVerification: NativeEmailAuth.Session?
    @Published private(set) var emailFailure: NativeEmailAuth.Failure?
    @Published private(set) var verificationAddress: String?
    @Published private(set) var verificationResendAfter: Date?
    private static let verificationResendInterval: TimeInterval = 60

    func discardPendingVerification() {
        guard phase != .working else { return }
        pendingVerification = nil
        verificationAddress = nil
        verificationResendAfter = nil
        emailFailure = nil
    }

    /// Tests replace the network with recorded answers; the app always uses URLSession.
    var testingTransport: NativeEmailAuth.Transport?

    var emailAuth: NativeEmailAuth? {
        if let testingTransport { return NativeEmailAuth(info: info, transport: testingTransport) }
        return NativeEmailAuth(info: info)
    }

    func signUpWithEmail(_ email: String, password: String) async {
        guard let auth = emailAuth else { emailFailure = .notConfigured; return }
        guard phase != .working else { return }
        discardPendingVerification()
        phase = .working
        defer { if phase == .working { phase = .idle } }
        do {
            let outcome = try await auth.signUp(email: email, password: password)
            pendingVerification = outcome.session
            verificationAddress = email
            // A failed first delivery can be retried immediately; a delivered e-mail observes
            // the 60-second cooldown so repeated taps cannot flood the inbox.
            verificationResendAfter = outcome.verificationFailure == nil
                ? Date().addingTimeInterval(Self.verificationResendInterval) : nil
            emailFailure = outcome.verificationFailure
        } catch let failure as NativeEmailAuth.Failure {
            emailFailure = failure
        } catch { emailFailure = .network }
    }

    func signInWithEmail(_ email: String, password: String, attachGuestData: Bool) async -> Bool {
        guard let auth = emailAuth else { emailFailure = .notConfigured; return false }
        guard phase != .working else { return false }
        discardPendingVerification()
        phase = .working
        defer { if phase == .working { phase = .idle } }
        do {
            let session = try await auth.signIn(email: email, password: password)
            let opened = await openVerified(session, auth: auth, attachGuestData: attachGuestData)
            if pendingVerification != nil { verificationAddress = email }
            return opened
        } catch let failure as NativeEmailAuth.Failure {
            emailFailure = failure
            return false
        } catch { emailFailure = .network; return false }
    }

    /// After the user opened the verification link: opens the account only if Google confirms it.
    func confirmVerification(attachGuestData: Bool) async -> Bool {
        guard phase != .working, let auth = emailAuth, let session = pendingVerification else { return false }
        phase = .working
        defer { if phase == .working { phase = .idle } }
        return await openVerified(session, auth: auth, attachGuestData: attachGuestData)
    }

    func confirmVerificationLink(_ link: String, attachGuestData: Bool) async -> Bool {
        guard phase != .working, let auth = emailAuth, let session = pendingVerification else { return false }
        phase = .working
        defer { if phase == .working { phase = .idle } }
        do {
            try await auth.applyVerificationLink(link, session: session)
            return await openVerified(session, auth: auth, attachGuestData: attachGuestData)
        } catch let failure as NativeEmailAuth.Failure {
            emailFailure = failure
            return false
        } catch { emailFailure = .network; return false }
    }

    func resendVerification(now: Date = .now) async {
        guard phase != .working, let auth = emailAuth, let session = pendingVerification,
              verificationResendAfter.map({ now >= $0 }) ?? true else { return }
        phase = .working
        defer { phase = .idle }
        do {
            try await auth.resendVerification(session)
            verificationResendAfter = now.addingTimeInterval(Self.verificationResendInterval)
            emailFailure = nil
        }
        catch let failure as NativeEmailAuth.Failure { emailFailure = failure }
        catch { emailFailure = .network }
    }

    /// True when the request left the device; the message never says whether an account exists.
    func sendPasswordReset(_ email: String) async -> Bool {
        guard let auth = emailAuth else { emailFailure = .notConfigured; return false }
        guard phase != .working, pendingVerification == nil else { return false }
        phase = .working
        defer { if phase == .working { phase = .idle } }
        do { try await auth.sendPasswordReset(email: email); emailFailure = nil; return true }
        catch let failure as NativeEmailAuth.Failure { emailFailure = failure; return false }
        catch { emailFailure = .network; return false }
    }

    private func openVerified(_ session: NativeEmailAuth.Session, auth: NativeEmailAuth, attachGuestData: Bool) async -> Bool {
        do {
            let uid = try await auth.verifiedUID(session)
            let known = try NativeAccountRegistry.load(defaults).contains {
                $0.links.contains { $0.provider == .email && $0.subject == uid }
            }
            guard open(.email, subject: uid, attachGuestData: attachGuestData), let id = account?.id else { return false }
            guard emailSessionSave(session.refreshToken, id) else {
                // Without the refresh token the Firebase user could never be deleted from the
                // device (App Review 5.1.1(v)): never open the account without it.
                if known {
                    NativeAccountRegistry.signOut(defaults)
                } else {
                    try? NativeAccountRegistry.delete(id, defaults: defaults)
                }
                account = nil
                phase = .failed
                emailFailure = .invalidResponse
                return false
            }
            pendingVerification = nil
            verificationAddress = nil
            verificationResendAfter = nil
            emailFailure = nil
            return true
        } catch let failure as NativeEmailAuth.Failure {
            if failure == .notVerified { pendingVerification = session }
            emailFailure = failure
            return false
        } catch { emailFailure = .network; return false }
    }

    // MARK: GitHub (existing Device Flow, identity validated against GitHub's API)

    /// Called by GitHubAuthView once GitHub confirmed the identity: links it as a VEKAID account.
    func completeGitHub(_ identity: GitHubAuthIdentity, attachGuestData: Bool) -> Bool {
        open(.github, subject: String(identity.id), attachGuestData: attachGuestData)
    }

    func signOut() {
        if let id = account?.id { emailSessionRemove(id) }
        pendingVerification = nil
        verificationAddress = nil
        verificationResendAfter = nil
        emailFailure = nil
        NativeAccountRegistry.signOut(defaults)
        account = nil
        phase = .idle
    }

    func deleteActiveAccount() async -> Bool {
        guard phase != .working, let id = account?.id else { return false }
        phase = .working
        // An email account also exists at Firebase: delete it there first (App Review 5.1.1(v)).
        // If the server cannot be reached, nothing is deleted and the user can retry.
        let serverDone = defaults.bool(forKey: Self.serverDeletedKey(id))
        if !serverDone && account?.links.contains(where: { $0.provider == .email }) == true {
            guard let auth = emailAuth, let refresh = emailSessionRead(id) else {
                phase = .failed
                return false
            }
            do {
                do {
                    let renewed = try await auth.refresh(refresh)
                    guard account?.id == id,
                          account?.links.contains(where: { $0.provider == .email && $0.subject == renewed.uid }) == true else {
                        throw NativeEmailAuth.Failure.invalidResponse
                    }
                    // Keep the rotated credential if the subsequent server deletion fails.
                    guard emailSessionSave(renewed.refreshToken, id) else {
                        phase = .failed
                        return false
                    }
                    try await auth.deleteUser(renewed)
                    guard account?.id == id else { return false }
                } catch NativeEmailAuth.Failure.userNotFound {
                    // Already deleted by an earlier attempt whose local cleanup failed.
                    guard account?.id == id else { return false }
                }
                // The Firebase user is gone: remember it so a failed local deletion can be
                // retried without contacting the server again.
                defaults.set(true, forKey: Self.serverDeletedKey(id))
            } catch {
                phase = .failed
                return false
            }
        }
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

    /// Resume marker for an email account already deleted at Firebase; it lives in the
    /// account's own defaults namespace and disappears with the rest of the space.
    static func serverDeletedKey(_ id: UUID) -> String {
        NativeAccounts.Space.account(id).key("vekaid.native.email-server-deleted.v1")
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

/// Everything that belongs to the person in the active space, as one JSON file (App Review
/// 5.1.1; Google Play user-data policy). Sign-in tokens and keychain items are never exported,
/// and nothing of another space (guest or account) is included.
enum NativeAccountExport {
    static let format = "vekaid.personal-export.v1"
    /// The Application Support folders that hold personal files (`NativeAccounts.personalFolder`).
    static let folders = ["VEKAID-Local", "VEKAIDAcademy"]

    struct Archive: Codable, Equatable {
        let format: String
        let exportedAt: Date
        /// "guest", or the VEKAID account identifier: never a provider identifier.
        let space: String
        /// Personal values of the active space, keyed by their base key (property-list data).
        let values: [String: Data]
        /// Personal files, keyed by "<folder>/<relative path>".
        let files: [String: Data]
    }

    static func archive(defaults: UserDefaults = .standard, supportRoot: URL? = nil, now: Date = .now) throws -> Archive {
        let space = NativeAccounts.activeSpace(defaults)
        var values: [String: Data] = [:]
        for key in NativeAccounts.personalKeys {
            guard let object = defaults.object(forKey: space.key(key)) else { continue }
            values[key] = try (object as? Data)
                ?? PropertyListSerialization.data(fromPropertyList: object, format: .xml, options: 0)
        }
        let root = try supportRoot ?? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        var files: [String: Data] = [:]
        for folder in folders {
            // Symlinks resolved on both sides (/var and /private/var on Apple systems).
            let base = space.directory(root.appendingPathComponent(folder, isDirectory: true)).resolvingSymlinksInPath()
            guard let walker = FileManager.default.enumerator(at: base, includingPropertiesForKeys: [.isRegularFileKey]) else { continue }
            for case let file as URL in walker {
                let path = file.resolvingSymlinksInPath().path
                guard path.hasPrefix(base.path + "/") else { continue }
                let relative = String(path.dropFirst(base.path.count + 1))
                // The guest folder also contains the accounts' sub-folders: never export them.
                if space == .guest, relative.hasPrefix("accounts/") { continue }
                guard (try? file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
                files[folder + "/" + relative] = try Data(contentsOf: file)
            }
        }
        let name: String
        switch space {
        case .guest: name = "guest"
        case .account(let id): name = id.uuidString.lowercased()
        }
        return Archive(format: format, exportedAt: now, space: name, values: values, files: files)
    }

    /// Writes the archive to a new temporary file for the share sheet.
    static func write(_ archive: Archive, directory: URL = FileManager.default.temporaryDirectory) throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let stamp = ISO8601DateFormatter().string(from: archive.exportedAt).replacingOccurrences(of: ":", with: "-")
        let url = directory.appendingPathComponent("VEKAID-export-\(stamp).json")
        try encoder.encode(archive).write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}

/// Apple may revoke the app's access at any time (Settings › Apple ID › Sign in with Apple).
/// At launch and when the account centre opens, a revoked or unknown Apple credential closes
/// the account on this device; its data stays in its space (HIG, Managing accounts).
public enum NativeAccountMaintenance {
    static func closesAccount(_ state: ASAuthorizationAppleIDProvider.CredentialState) -> Bool {
        state == .revoked || state == .notFound
    }

    /// True when the open account was closed because Apple revoked it.
    @discardableResult
    public static func revalidate(defaults: UserDefaults = .standard) async -> Bool {
        guard let account = NativeAccountRegistry.active(defaults),
              let apple = account.links.first(where: { $0.provider == .apple }) else { return false }
        guard let state = try? await ASAuthorizationAppleIDProvider().credentialState(forUserID: apple.subject),
              closesAccount(state) else { return false }
        NativeAccountRegistry.signOut(defaults)
        return true
    }
}
