import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

enum GitHubAuthError: Error, Equatable {
    case unavailable, invalidResponse, invalidConfiguration, refused, expired, network
    case unexpectedPermissions, unauthorized, protectedStorage
}

struct GitHubAuthConfiguration: Equatable {
    static let infoKey = "VEKAIDGitHubOAuthClientID"
    let clientID: String

    init?(_ value: String?) {
        guard let value, (12...80).contains(value.utf8.count),
              value.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) })
        else { return nil }
        clientID = value
    }
}

struct GitHubAuthIdentity: Decodable, Equatable {
    let id: Int
    let login: String

    func validate() throws -> Self {
        guard id > 0, (1...39).contains(login.utf8.count),
              login.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 45 }),
              !login.hasPrefix("-"), !login.hasSuffix("-") else { throw GitHubAuthError.invalidResponse }
        return self
    }
}

struct GitHubAuthChallenge: Decodable {
    let device_code: String
    let user_code: String
    let verification_uri: String
    let expires_in: Int
    let interval: Int

    func validate() throws -> Self {
        let segments = user_code.split(separator: "-", omittingEmptySubsequences: false)
        guard verification_uri == GitHubAuthProtocol.verificationURL.absoluteString,
              segments.count == 2, segments.allSatisfy({ $0.utf8.count == 4 && $0.utf8.allSatisfy({
                  (48...57).contains($0) || (65...90).contains($0)
              }) }),
              GitHubAuthProtocol.opaque(device_code),
              (1...900).contains(expires_in), (1...300).contains(interval)
        else { throw GitHubAuthError.invalidResponse }
        return self
    }
}

struct GitHubAuthCredential: Codable, Equatable {
    let token: String
    let expiresAt: Date
    func valid(at date: Date) -> Bool { expiresAt > date && GitHubAuthProtocol.opaque(token) }
}

enum GitHubAuthPoll {
    case pending, slowdown, credential(GitHubAuthCredential)
}

struct GitHubAuthSchedule {
    private(set) var seconds: Int

    init(minimum: Int) { seconds = max(5, minimum) }
    mutating func slowDown() { seconds += 5 }
    mutating func backOff(retryAfter: Int? = nil) {
        seconds = max(seconds + 5, max(min(seconds * 2, 900), retryAfter ?? 0))
    }
}

enum GitHubAuthProtocol {
    static let authorizationsURL = URL(string: "https://github.com/settings/applications")!
    static let verificationURL = URL(string: "https://github.com/login/device")!
    private static let challengeURL = URL(string: "https://github.com/login/device/code")!
    private static let tokenURL = URL(string: "https://github.com/login/oauth/access_token")!
    private static let identityURL = URL(string: "https://api.github.com/user")!
    static let maxBytes = 32_768

    private struct Response: Decodable {
        let access_token: String?
        let token_type: String?
        let scope: String?
        let error: String?
        let expires_in: Int?
    }

    static func opaque(_ value: String) -> Bool {
        (20...512).contains(value.utf8.count) &&
            value.utf8.allSatisfy { (48...57).contains($0) || (65...90).contains($0) ||
                                   (97...122).contains($0) || $0 == 45 || $0 == 95 }
    }

    static func challengeRequest(_ config: GitHubAuthConfiguration) -> URLRequest {
        // Device Flow scope defaults to no requested permissions. An explicit empty scope is sent.
        form(challengeURL, [("client_id", config.clientID), ("scope", "")])
    }

    static func pollRequest(_ config: GitHubAuthConfiguration, _ challenge: GitHubAuthChallenge) -> URLRequest {
        form(tokenURL, [("client_id", config.clientID), ("device_code", challenge.device_code),
                        ("grant_type", "urn:ietf:params:oauth:grant-type:device_code")])
    }

    static func identityRequest(_ credential: GitHubAuthCredential) -> URLRequest {
        var request = URLRequest(url: identityURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("VEKAID-Native", forHTTPHeaderField: "User-Agent")
        request.setValue("Bearer " + credential.token, forHTTPHeaderField: "Authorization")
        return request
    }

    static func parseChallenge(_ data: Data) throws -> GitHubAuthChallenge {
        try decode(GitHubAuthChallenge.self, data).validate()
    }

    static func parseIdentity(_ data: Data) throws -> GitHubAuthIdentity {
        try decode(GitHubAuthIdentity.self, data).validate()
    }

    // No HTTP success may revive an expired credential, including a response received
    // after the credential expired while the device waited for the network.
    static func verifiedIdentity(status: Int, data: Data, credential: GitHubAuthCredential,
                                 now: Date) throws -> GitHubAuthIdentity {
        guard credential.valid(at: now) else { throw GitHubAuthError.expired }
        if status == 401 { throw GitHubAuthError.unauthorized }
        guard status == 200 else { throw GitHubAuthError.unavailable }
        return try parseIdentity(data)
    }

    static func parsePoll(_ data: Data, now: Date) throws -> GitHubAuthPoll {
        let response = try decode(Response.self, data)
        if let error = response.error {
            guard response.access_token == nil else { throw GitHubAuthError.invalidResponse }
            switch error {
            case "authorization_pending": return .pending
            case "slow_down": return .slowdown
            case "expired_token", "incorrect_device_code": throw GitHubAuthError.expired
            case "access_denied": throw GitHubAuthError.refused
            case "incorrect_client_credentials", "device_flow_disabled": throw GitHubAuthError.invalidConfiguration
            default: throw GitHubAuthError.invalidResponse
            }
        }
        guard let token = response.access_token, opaque(token), response.token_type?.lowercased() == "bearer",
              let scope = response.scope else { throw GitHubAuthError.invalidResponse }
        guard scope.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GitHubAuthError.unexpectedPermissions
        }
        let localMax = 30 * 24 * 60 * 60
        let ttl = min(localMax, response.expires_in ?? localMax)
        guard ttl > 0 else { throw GitHubAuthError.expired }
        return .credential(GitHubAuthCredential(token: token, expiresAt: now.addingTimeInterval(Double(ttl))))
    }

    private static func form(_ url: URL, _ values: [(String, String)]) -> URLRequest {
        func encode(_ s: String) -> String {
            s.utf8.map { b -> String in
                if (48...57).contains(b) || (65...90).contains(b) || (97...122).contains(b) || [45, 46, 95, 126].contains(b) {
                    return String(UnicodeScalar(b))
                }
                return String(format: "%%%02X", b)
            }.joined()
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(values.map { encode($0.0) + "=" + encode($0.1) }.joined(separator: "&").utf8)
        return request
    }

    private static func decode<T: Decodable>(_ type: T.Type, _ data: Data) throws -> T {
        guard !data.isEmpty, data.count <= maxBytes,
              let value = try? JSONDecoder().decode(type, from: data) else { throw GitHubAuthError.invalidResponse }
        return value
    }
}
