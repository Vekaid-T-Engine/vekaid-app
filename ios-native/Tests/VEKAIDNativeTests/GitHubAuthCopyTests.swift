import XCTest
@testable import VEKAIDNative

final class GitHubAuthCopyTests: XCTestCase {
    func testAllShellLocalesDiscloseLocalLogoutAndRevocation() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(GitHubAuthCopy.supportedLocales, locales)
        for locale in locales {
            let entries = GitHubAuthCopy.Key.allCases.map { GitHubAuthCopy.text($0, locale) }
            XCTAssertEqual(Set(entries).count, entries.count)
            XCTAssertTrue(entries.allSatisfy { !$0.isEmpty })
        }
        let url = GitHubAuthProtocol.authorizationsURL
        XCTAssertEqual(url.scheme, "https")
        XCTAssertEqual(url.host, "github.com")
        XCTAssertEqual(url.path, "/settings/applications")
        XCTAssertNil(url.query)
    }
}
