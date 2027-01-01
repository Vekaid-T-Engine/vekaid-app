import XCTest
@testable import VEKAIDNative

final class GitHubAppAccessTests: XCTestCase {
    private let config = GitHubApp.Configuration(clientID: "Iv23liTESTCLIENT01", slug: "vekaid-reader")!
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private var token: GitHubApp.Credential {
        GitHubApp.Credential(token: "ghu_" + String(repeating: "a", count: 36), expiresAt: now.addingTimeInterval(3600),
                             refreshToken: "ghr_" + String(repeating: "b", count: 60), refreshExpiresAt: now.addingTimeInterval(86_400))
    }
    private let repo = GitHubApp.Repository(id: 7, fullName: "ada/notes", isPrivate: true,
                                            url: URL(string: "https://github.com/ada/notes")!, description: nil, language: "Swift")

    private func body(_ request: URLRequest) -> String { String(decoding: request.httpBody ?? Data(), as: UTF8.self) }

    func testDiscoveryBudgetCapsEachRequestAndRejectsElapsedDeadline() throws {
        XCTAssertEqual(GitHubApp.discoveryBudget, .seconds(60))
        XCTAssertEqual(try GitHubApp.requestTimeout(remaining: .seconds(60)), 15)
        XCTAssertEqual(try GitHubApp.requestTimeout(remaining: .milliseconds(2500)), 2.5, accuracy: 0.001)
        XCTAssertThrowsError(try GitHubApp.requestTimeout(remaining: .zero))
        XCTAssertThrowsError(try GitHubApp.requestTimeout(remaining: .seconds(-1)))
    }

    func testConfigurationAcceptsOnlyPlausibleClientIDsAndSlugs() {
        XCTAssertNotNil(GitHubApp.Configuration(clientID: "Iv1.0123456789abcdef", slug: "vekaid"))
        XCTAssertNil(GitHubApp.Configuration(clientID: nil, slug: "vekaid"))
        XCTAssertNil(GitHubApp.Configuration(clientID: "Iv23liTESTCLIENT01", slug: nil))
        XCTAssertNil(GitHubApp.Configuration(clientID: "Iv23li TEST", slug: "vekaid"))
        XCTAssertNil(GitHubApp.Configuration(clientID: "Iv23liTESTCLIENT01", slug: "Vekaid/../x"))
        XCTAssertEqual(config.installURL.absoluteString, "https://github.com/apps/vekaid-reader/installations/new")
    }

    func testNoSecretEverLeavesTheApp() throws {
        for request in [GitHubApp.challengeRequest(config), GitHubApp.pollRequest(config, deviceCode: "x"),
                        try GitHubApp.refreshRequest(config, token, now: now)] {
            XCTAssertEqual(request.url?.host, "github.com")
            XCTAssertFalse(body(request).contains("client_secret"))
            XCTAssertTrue(body(request).contains("client_id=Iv23liTESTCLIENT01"))
        }
        XCTAssertTrue(body(try GitHubApp.refreshRequest(config, token, now: now)).contains("grant_type=refresh_token"))
    }

    func testTokenParsingKeepsRefreshAndMapsErrors() throws {
        let ok = #"{"access_token":"ghu_\#(String(repeating: "c", count: 36))","token_type":"bearer","expires_in":28800,"refresh_token":"ghr_\#(String(repeating: "d", count: 60))","refresh_token_expires_in":15897600,"scope":""}"#
        guard case .credential(let c) = try GitHubApp.parseToken(Data(ok.utf8), now: now) else { return XCTFail() }
        XCTAssertEqual(c.expiresAt, now.addingTimeInterval(28_800))
        XCTAssertTrue(c.refreshable(at: now))
        XCTAssertEqual(try GitHubApp.parseToken(Data(#"{"error":"authorization_pending"}"#.utf8), now: now), .pending)
        XCTAssertEqual(try GitHubApp.parseToken(Data(#"{"error":"slow_down"}"#.utf8), now: now), .slowdown)
        XCTAssertThrowsError(try GitHubApp.parseToken(Data(#"{"error":"access_denied"}"#.utf8), now: now)) {
            XCTAssertEqual($0 as? GitHubApp.Failure, .unauthorized)
        }
        XCTAssertThrowsError(try GitHubApp.parseToken(Data(#"{"error":"bad_refresh_token"}"#.utf8), now: now)) {
            XCTAssertEqual($0 as? GitHubApp.Failure, .expired)
        }
        XCTAssertThrowsError(try GitHubApp.parseToken(Data(#"{"access_token":"short","token_type":"bearer"}"#.utf8), now: now))
    }

    func testExpiredCredentialSendsNothing() {
        let old = GitHubApp.Credential(token: token.token, expiresAt: now.addingTimeInterval(-1), refreshToken: nil, refreshExpiresAt: nil)
        XCTAssertThrowsError(try GitHubApp.installationsRequest(old, now: now))
        XCTAssertThrowsError(try GitHubApp.refreshRequest(config, old, now: now))
    }

    func testOnlyUserScopedEndpointsAreCalled() throws {
        XCTAssertEqual(try GitHubApp.installationsRequest(token, now: now).url?.path, "/user/installations")
        XCTAssertEqual(try GitHubApp.repositoriesRequest(token, installation: 42, page: 1, now: now).url?.path,
                       "/user/installations/42/repositories")
        let items = try GitHubApp.itemsRequest(repository: repo, credential: token, now: now)
        XCTAssertEqual(items.url?.host, "api.github.com")
        XCTAssertEqual(items.url?.path, "/repos/ada/notes/issues")
        XCTAssertEqual(items.value(forHTTPHeaderField: "Authorization"), "Bearer " + token.token)
        XCTAssertEqual(items.httpMethod ?? "GET", "GET")
    }

    private func installations(slug: String = "vekaid-reader", permissions: String = #"{"metadata":"read","issues":"read","pull_requests":"read"}"#) -> Data {
        Data(#"{"total_count":1,"installations":[{"id":42,"app_slug":"\#(slug)","account":{"id":9,"login":"ada"},"permissions":\#(permissions)}]}"#.utf8)
    }

    func testInstallationsMustBeOursAndReadOnly() throws {
        XCTAssertEqual(try GitHubApp.parseInstallations(installations(), config: config).map(\.id), [42])
        XCTAssertThrowsError(try GitHubApp.parseInstallations(installations(slug: "other-app"), config: config)) {
            XCTAssertEqual($0 as? GitHubApp.Failure, .foreignInstallation)
        }
        XCTAssertThrowsError(try GitHubApp.parseInstallations(installations(permissions: #"{"metadata":"read","issues":"write"}"#), config: config)) {
            XCTAssertEqual($0 as? GitHubApp.Failure, .writePermission)
        }
        XCTAssertThrowsError(try GitHubApp.parseInstallations(installations(permissions: #"{"metadata":"read","contents":"read"}"#), config: config)) {
            XCTAssertEqual($0 as? GitHubApp.Failure, .writePermission, "a permission outside the allowed set is refused")
        }
    }

    func testRepositoriesAreValidatedAgainstTheirOwnURL() throws {
        let good = #"{"total_count":1,"repositories":[{"id":7,"full_name":"ada/notes","private":true,"html_url":"https://github.com/ada/notes","description":"d","language":"Swift"}]}"#
        XCTAssertEqual(try GitHubApp.parseRepositories(Data(good.utf8)), [GitHubApp.Repository(id: 7, fullName: "ada/notes", isPrivate: true, url: URL(string: "https://github.com/ada/notes")!, description: "d", language: "Swift")])
        let spoofed = good.replacingOccurrences(of: "https://github.com/ada/notes", with: "https://evil.example/ada/notes")
        XCTAssertThrowsError(try GitHubApp.parseRepositories(Data(spoofed.utf8)))
        let traversal = good.replacingOccurrences(of: "ada/notes", with: "ada/..")
        XCTAssertThrowsError(try GitHubApp.parseRepositories(Data(traversal.utf8)))
    }

    func testItemsSplitPullRequestsFromIssuesAndBecomeLocalMissions() throws {
        let json = #"""
        [{"id":1,"number":3,"title":"Fix login","html_url":"https://github.com/ada/notes/pull/3","user":{"id":9,"login":"ada"},"updated_at":"2026-12-01T10:00:00Z","pull_request":{"html_url":"https://github.com/ada/notes/pull/3"}},
         {"id":2,"number":4,"title":"Crash on start","html_url":"https://github.com/ada/notes/issues/4","user":{"id":10,"login":"bob"},"updated_at":"2026-12-02T10:00:00Z"}]
        """#
        let items = try GitHubApp.parseItems(Data(json.utf8), repository: repo)
        XCTAssertEqual(items.map(\.kind), [.pullRequest, .issue])
        XCTAssertEqual(items[1].updatedAt, "2026-12-02")
        let mission = GitHubApp.mission(from: items[1], repository: repo)
        XCTAssertEqual(mission.title, "Crash on start")
        XCTAssertEqual(mission.context, "ada/notes #4 · https://github.com/ada/notes/issues/4")
        let wrong = json.replacingOccurrences(of: "ada/notes/issues/4", with: "eve/other/issues/4")
        XCTAssertThrowsError(try GitHubApp.parseItems(Data(wrong.utf8), repository: repo))
    }

    func testCopyCoversAllSupportedLanguages() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(GitHubAppCopy.hasCopy(locale), locale)
            XCTAssertFalse(GitHubAppCopy.text(.title, locale).isEmpty, locale)
        }
    }
}
