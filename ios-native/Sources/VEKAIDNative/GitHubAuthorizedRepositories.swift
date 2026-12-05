import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Public repositories owned by the account verified through VEKAID's scope-free Device Flow.
enum GitHubAuthorizedRepositories {
    static let pageSize = 5
    static let pageLimit = 10
    static let maxBytes = 96 * 1024

    struct Repository: Identifiable, Equatable, Sendable {
        let id: Int
        let name: String
        let url: URL
    }

    private struct WireRepository: Decodable {
        let id: Int
        let name: String
        let owner: GitHubAuthIdentity
        let visibility: String
        let `private`: Bool
    }

    static func request(_ credential: GitHubAuthCredential, page: Int, now: Date) throws -> URLRequest {
        guard credential.valid(at: now) else { throw GitHubAuthError.expired }
        guard (1...pageLimit).contains(page) else { throw GitHubAuthError.invalidResponse }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.github.com"
        components.path = "/user/repos"
        components.queryItems = [
            .init(name: "visibility", value: "public"),
            .init(name: "affiliation", value: "owner"),
            .init(name: "sort", value: "updated"),
            .init(name: "direction", value: "desc"),
            .init(name: "per_page", value: String(pageSize)),
            .init(name: "page", value: String(page))
        ]
        guard let url = components.url else { throw GitHubAuthError.invalidConfiguration }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("VEKAID-Native", forHTTPHeaderField: "User-Agent")
        request.setValue("Bearer " + credential.token, forHTTPHeaderField: "Authorization")
        return request
    }

    static func read(_ data: Data, account: GitHubAuthIdentity) throws -> [Repository] {
        let verified = try account.validate()
        guard (1...maxBytes).contains(data.count),
              let rows = try? JSONDecoder().decode([WireRepository].self, from: data),
              rows.count <= pageSize else { throw GitHubAuthError.invalidResponse }
        var seen = Set<Int>()
        return try rows.map { row in
            let owner = try row.owner.validate()
            guard row.id > 0, seen.insert(row.id).inserted, !row.private, row.visibility == "public",
                  owner.id == verified.id, owner.login.caseInsensitiveCompare(verified.login) == .orderedSame,
                  row.name != ".", row.name != "..",
                  row.name.range(of: #"^[A-Za-z0-9._-]{1,100}\z"#, options: .regularExpression) != nil,
                  let url = URL(string: "https://github.com/" + verified.login + "/" + row.name) else {
                throw GitHubAuthError.invalidResponse
            }
            return Repository(id: row.id, name: row.name, url: url)
        }
    }
}
