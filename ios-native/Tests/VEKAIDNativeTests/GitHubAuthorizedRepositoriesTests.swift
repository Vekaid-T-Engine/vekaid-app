import Foundation
import XCTest
@testable import VEKAIDNative

final class GitHubAuthorizedRepositoriesTests: XCTestCase {
    let identity = GitHubAuthIdentity(id: 12, login: "vekaid-test")
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    var credential: GitHubAuthCredential {
        .init(token: "fictional_token_for_test_0123456789", expiresAt: now.addingTimeInterval(30))
    }

    private func list(_ rows: String) -> Data { Data(("[" + rows + "]").utf8) }
    private func item(name: String = "repository", visibility: String = "public",
                      privateRepo: Bool = false, owner: Int = 12, id: Int = 4) -> String {
        """
        {"id":\(id),"name":"\(name)","owner":{"id":\(owner),"login":"vekaid-test"},"private":\(privateRepo),"visibility":"\(visibility)","html_url":"https://unexpected.invalid/"}
        """
    }

    func testReadEndpointIsFixedBoundedAndNeverRequestsPrivateAccess() throws {
        let request = try GitHubAuthorizedRepositories.request(credential, page: 2, now: now)
        let url = try XCTUnwrap(request.url)
        let pieces = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(pieces.scheme, "https")
        XCTAssertEqual(pieces.host, "api.github.com")
        XCTAssertEqual(pieces.path, "/user/repos")
        let params = Dictionary(uniqueKeysWithValues: (pieces.queryItems ?? []).map { ($0.name, $0.value) })
        XCTAssertEqual(params["visibility"], "public")
        XCTAssertEqual(params["affiliation"], "owner")
        XCTAssertEqual(params["per_page"], "5")
        XCTAssertEqual(params["page"], "2")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer " + credential.token)
        XCTAssertNil(request.httpBody)
        XCTAssertThrowsError(try GitHubAuthorizedRepositories.request(credential, page: 11, now: now))
        XCTAssertThrowsError(try GitHubAuthorizedRepositories.request(credential, page: 1, now: now.addingTimeInterval(31))) {
            XCTAssertEqual($0 as? GitHubAuthError, .expired)
        }
    }

    func testOwnPublicRepositoriesHaveSafeLinksAndNoFetchedRedirect() throws {
        let values = try GitHubAuthorizedRepositories.read(list(item(name: "app.v1")), account: identity)
        XCTAssertEqual(values.map(\.name), ["app.v1"])
        XCTAssertEqual(values.first?.url.absoluteString, "https://github.com/vekaid-test/app.v1")
        XCTAssertEqual(try GitHubAuthorizedRepositories.read(list(""), account: identity), [])
    }

    func testWrongOwnerPrivateDataAndUnsafeNamesFailClosed() throws {
        for row in [item(owner: 13), item(visibility: "internal"), item(privateRepo: true),
                    item(name: ".."), item(name: "x/y"), item(name: "x?q"), item(id: 0)] {
            XCTAssertThrowsError(try GitHubAuthorizedRepositories.read(list(row), account: identity))
        }
    }

    func testMalformedDuplicatesAndUnboundedResponsesAreRejected() throws {
        XCTAssertThrowsError(try GitHubAuthorizedRepositories.read(list(item() + "," + item()), account: identity))
        XCTAssertThrowsError(try GitHubAuthorizedRepositories.read(Data(repeating: 0, count: 100_000), account: identity))
        let rows = (1...6).map { item(id: $0) }.joined(separator: ",")
        XCTAssertThrowsError(try GitHubAuthorizedRepositories.read(list(rows), account: identity))
    }
}
