import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Read-only access to the repositories that each user chooses, through VEKAID's GitHub App
/// (owner authorization of 7 December 2026). See ios-native/GITHUB-APP.md.
///
/// - The user installs the app on github.com and picks the repositories there; VEKAID never
///   chooses for them and never sees a repository they did not pick.
/// - Sign-in is GitHub's Device Flow with the app's public client ID. No client secret and no
///   private key exist in the app: user access tokens obtained by Device Flow are refreshed
///   without a client secret, and the private key is only for app/installation tokens, which
///   VEKAID does not use.
/// - Every installation is checked: it must belong to the configured app and grant read-only
///   permissions from the allowed set, otherwise nothing is shown.
/// - Owner resources are never shown to anyone else: only `/user/...` endpoints are called, so
///   each user sees what *their* token can read.
enum GitHubApp {
    static let clientIDKey = "VEKAIDGitHubAppClientID"
    static let slugKey = "VEKAIDGitHubAppSlug"
    /// The only permissions the app may hold, all read-only.
    static let allowedPermissions: Set<String> = ["metadata", "pull_requests", "issues"]
    static let maxBytes = 96 * 1024
    static let pageSize = 10

    /// A finite budget for the complete multi-page repository discovery, including token refresh.
    /// No new request starts after the deadline; the per-resource limit cannot exceed 15 seconds.
    static let discoveryBudget: Duration = .seconds(60)

    static func requestTimeout(remaining: Duration) throws -> TimeInterval {
        let parts = remaining.components
        let seconds = Double(parts.seconds) + Double(parts.attoseconds) / 1e18
        guard seconds >= 0.001 else { throw GitHubAuthError.network }
        return min(15, seconds)
    }

    enum Failure: Error, Equatable {
        case notConfigured, invalidResponse, unauthorized, expired, writePermission, foreignInstallation
    }

    struct Configuration: Equatable {
        let clientID: String
        let slug: String

        /// GitHub App client IDs look like `Iv23li…` (older ones `Iv1.…`); slugs are the app's URL name.
        init?(clientID: String?, slug: String?) {
            guard let clientID, (10...80).contains(clientID.utf8.count),
                  clientID.utf8.allSatisfy({ GitHubApp.isAlnum($0) || $0 == 46 }),
                  let slug, (1...34).contains(slug.utf8.count),
                  slug.utf8.allSatisfy({ GitHubApp.isLowerAlnum($0) || $0 == 45 }),
                  !slug.hasPrefix("-"), !slug.hasSuffix("-")
            else { return nil }
            self.clientID = clientID
            self.slug = slug
        }

        static func bundled(_ bundle: Bundle = .main) -> Configuration? {
            Configuration(clientID: bundle.object(forInfoDictionaryKey: clientIDKey) as? String,
                          slug: bundle.object(forInfoDictionaryKey: slugKey) as? String)
        }

        /// Where the user installs the app and selects repositories.
        var installURL: URL { URL(string: "https://github.com/apps/\(slug)/installations/new")! }
    }

    /// Where the user changes the repository selection or uninstalls the app.
    static let installationsURL = URL(string: "https://github.com/settings/installations")!
    /// Where the user revokes VEKAID's authorization (all tokens).
    static let authorizationsURL = URL(string: "https://github.com/settings/apps/authorizations")!

    // MARK: Credentials

    struct Credential: Codable, Equatable {
        let token: String
        let expiresAt: Date
        let refreshToken: String?
        let refreshExpiresAt: Date?

        func valid(at date: Date) -> Bool { expiresAt > date && GitHubAuthProtocol.opaque(token) }
        func refreshable(at date: Date) -> Bool {
            guard let refreshToken, let refreshExpiresAt else { return false }
            return refreshExpiresAt > date && GitHubAuthProtocol.opaque(refreshToken)
        }
    }

    private struct TokenResponse: Decodable {
        let access_token: String?
        let token_type: String?
        let expires_in: Int?
        let refresh_token: String?
        let refresh_token_expires_in: Int?
        let error: String?
    }

    enum Poll: Equatable { case pending, slowdown, credential(Credential) }

    static func challengeRequest(_ config: Configuration) -> URLRequest {
        // GitHub Apps ignore OAuth scopes: permissions come from the app's settings.
        form("https://github.com/login/device/code", [("client_id", config.clientID)])
    }

    static func pollRequest(_ config: Configuration, deviceCode: String) -> URLRequest {
        form("https://github.com/login/oauth/access_token",
             [("client_id", config.clientID), ("device_code", deviceCode),
              ("grant_type", "urn:ietf:params:oauth:grant-type:device_code")])
    }

    /// Device Flow tokens are refreshed with the client ID alone: no client secret in the app.
    static func refreshRequest(_ config: Configuration, _ credential: Credential, now: Date) throws -> URLRequest {
        guard credential.refreshable(at: now), let refresh = credential.refreshToken else { throw Failure.expired }
        return form("https://github.com/login/oauth/access_token",
                    [("client_id", config.clientID), ("grant_type", "refresh_token"), ("refresh_token", refresh)])
    }

    static func parseToken(_ data: Data, now: Date) throws -> Poll {
        guard (1...maxBytes).contains(data.count),
              let response = try? JSONDecoder().decode(TokenResponse.self, from: data) else { throw Failure.invalidResponse }
        if let error = response.error {
            guard response.access_token == nil else { throw Failure.invalidResponse }
            switch error {
            case "authorization_pending": return .pending
            case "slow_down": return .slowdown
            case "expired_token", "incorrect_device_code", "bad_refresh_token": throw Failure.expired
            case "access_denied": throw Failure.unauthorized
            default: throw Failure.invalidResponse
            }
        }
        guard let token = response.access_token, GitHubAuthProtocol.opaque(token),
              response.token_type?.lowercased() == "bearer" else { throw Failure.invalidResponse }
        // Expiring tokens (GitHub's default for apps): 8 h access, refresh valid for months.
        // A non-expiring token is capped locally at 30 days, then the user signs in again.
        let localMax = 30 * 24 * 60 * 60
        let ttl = min(localMax, response.expires_in ?? localMax)
        guard ttl > 0 else { throw Failure.expired }
        var refreshExpiry: Date?
        if let refresh = response.refresh_token {
            guard GitHubAuthProtocol.opaque(refresh), let life = response.refresh_token_expires_in, life > ttl
            else { throw Failure.invalidResponse }
            refreshExpiry = now.addingTimeInterval(Double(life))
        }
        return .credential(Credential(token: token, expiresAt: now.addingTimeInterval(Double(ttl)),
                                      refreshToken: response.refresh_token, refreshExpiresAt: refreshExpiry))
    }

    // MARK: Resources

    struct Account: Decodable, Equatable, Hashable {
        let id: Int
        let login: String
    }

    struct Installation: Identifiable, Equatable {
        let id: Int
        let account: Account
        let permissions: [String: String]
    }

    struct Repository: Identifiable, Equatable, Hashable {
        let id: Int
        let fullName: String
        let isPrivate: Bool
        let url: URL
        let description: String?
        let language: String?
    }

    struct Item: Identifiable, Equatable {
        enum Kind: String { case pullRequest, issue }
        let id: Int
        let kind: Kind
        let number: Int
        let title: String
        let url: URL
        let author: String
        let updatedAt: String
    }

    static func installationsRequest(_ credential: Credential, now: Date) throws -> URLRequest {
        try api("/user/installations", [("per_page", "100")], credential, now)
    }

    static func repositoriesRequest(_ credential: Credential, installation: Int, page: Int, now: Date) throws -> URLRequest {
        guard installation > 0, (1...20).contains(page) else { throw Failure.invalidResponse }
        return try api("/user/installations/\(installation)/repositories",
                       [("per_page", String(pageSize)), ("page", String(page))], credential, now)
    }

    /// Open issues and pull requests in one light request: the issues endpoint lists both, while
    /// the pulls endpoint embeds whole repository objects (tens of kilobytes per item).
    static func itemsRequest(repository: Repository, credential: Credential, now: Date) throws -> URLRequest {
        try api("/repos/\(repository.fullName)/issues",
                [("state", "open"), ("per_page", "10"), ("sort", "updated"), ("direction", "desc")], credential, now)
    }

    private struct WireInstallations: Decodable {
        struct Row: Decodable {
            let id: Int
            let app_slug: String
            let account: Account
            let permissions: [String: String]
        }
        let installations: [Row]
    }

    /// Only installations of VEKAID's own app, with read-only permissions from the allowed set.
    static func parseInstallations(_ data: Data, config: Configuration) throws -> [Installation] {
        guard (1...maxBytes).contains(data.count),
              let wire = try? JSONDecoder().decode(WireInstallations.self, from: data) else { throw Failure.invalidResponse }
        return try wire.installations.map { row in
            guard row.app_slug == config.slug else { throw Failure.foreignInstallation }
            for (name, level) in row.permissions {
                guard allowedPermissions.contains(name), level == "read" else { throw Failure.writePermission }
            }
            guard row.id > 0, row.account.id > 0, validLogin(row.account.login) else { throw Failure.invalidResponse }
            return Installation(id: row.id, account: row.account, permissions: row.permissions)
        }
    }

    private struct WireRepositories: Decodable {
        struct Row: Decodable {
            let id: Int
            let full_name: String
            let `private`: Bool
            let html_url: String
            let description: String?
            let language: String?
            let permissions: [String: Bool]?
        }
        let repositories: [Row]
    }

    static func parseRepositories(_ data: Data) throws -> [Repository] {
        guard (1...maxBytes).contains(data.count),
              let wire = try? JSONDecoder().decode(WireRepositories.self, from: data),
              wire.repositories.count <= pageSize else { throw Failure.invalidResponse }
        var seen = Set<Int>()
        return try wire.repositories.map { row in
            let parts = row.full_name.split(separator: "/", omittingEmptySubsequences: false)
            guard row.id > 0, seen.insert(row.id).inserted, parts.count == 2, validLogin(String(parts[0])),
                  String(parts[1]).range(of: #"^[A-Za-z0-9._-]{1,100}\z"#, options: .regularExpression) != nil,
                  parts[1] != ".", parts[1] != "..",
                  row.html_url == "https://github.com/" + row.full_name, let url = URL(string: row.html_url)
            else { throw Failure.invalidResponse }
            return Repository(id: row.id, fullName: row.full_name, isPrivate: row.private, url: url,
                              description: row.description.map { String($0.prefix(300)) },
                              language: row.language.map { String($0.prefix(40)) })
        }
    }

    private struct WireItem: Decodable {
        let id: Int
        let number: Int
        let title: String
        let html_url: String
        let user: Account
        let updated_at: String
        let pull_request: PullMarker?
        struct PullMarker: Decodable { let html_url: String? }
    }

    /// Open pull requests and issues of one repository, each kind recognized by GitHub's own
    /// `pull_request` marker and checked against its expected URL.
    static func parseItems(_ data: Data, repository: Repository) throws -> [Item] {
        guard (1...maxBytes).contains(data.count),
              let rows = try? JSONDecoder().decode([WireItem].self, from: data), rows.count <= 10
        else { throw Failure.invalidResponse }
        var seen = Set<Int>()
        return try rows.map { row in
            let kind: Item.Kind = row.pull_request == nil ? .issue : .pullRequest
            let segment = kind == .pullRequest ? "/pull/" : "/issues/"
            guard row.id > 0, seen.insert(row.id).inserted, row.number > 0, validLogin(row.user.login),
                  row.html_url == "https://github.com/" + repository.fullName + segment + String(row.number),
                  let url = URL(string: row.html_url) else { throw Failure.invalidResponse }
            return Item(id: row.id, kind: kind, number: row.number, title: String(row.title.prefix(200)), url: url,
                        author: row.user.login, updatedAt: String(row.updated_at.prefix(10)))
        }
    }

    /// A local mission drafted from an issue or pull request the user chose. Nothing is written
    /// to GitHub (the app has no write permission).
    static func mission(from item: Item, repository: Repository) -> Mission {
        Mission(title: String(item.title.prefix(NativeMissionChanges.maxTitle)),
                context: repository.fullName + " #" + String(item.number) + " · " + item.url.absoluteString)
    }

    // MARK: Helpers

    static func validLogin(_ login: String) -> Bool {
        (1...39).contains(login.utf8.count) && login.utf8.allSatisfy { isAlnum($0) || $0 == 45 }
            && !login.hasPrefix("-") && !login.hasSuffix("-")
    }

    fileprivate static func isAlnum(_ b: UInt8) -> Bool { (48...57).contains(b) || (65...90).contains(b) || (97...122).contains(b) }
    fileprivate static func isLowerAlnum(_ b: UInt8) -> Bool { (48...57).contains(b) || (97...122).contains(b) }

    private static func api(_ path: String, _ query: [(String, String)], _ credential: Credential, _ now: Date) throws -> URLRequest {
        guard credential.valid(at: now) else { throw Failure.expired }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.github.com"
        components.path = path
        components.queryItems = query.map { URLQueryItem(name: $0.0, value: $0.1) }
        guard let url = components.url else { throw Failure.invalidResponse }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("VEKAID-Native", forHTTPHeaderField: "User-Agent")
        request.setValue("Bearer " + credential.token, forHTTPHeaderField: "Authorization")
        return request
    }

    private static func form(_ url: String, _ values: [(String, String)]) -> URLRequest {
        func encode(_ s: String) -> String {
            s.utf8.map { b -> String in
                isAlnum(b) || [45, 46, 95, 126].contains(b) ? String(UnicodeScalar(b)) : String(format: "%%%02X", b)
            }.joined()
        }
        var request = URLRequest(url: URL(string: url)!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(values.map { encode($0.0) + "=" + encode($0.1) }.joined(separator: "&").utf8)
        return request
    }
}
