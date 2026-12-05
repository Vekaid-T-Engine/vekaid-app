import XCTest
@testable import VEKAIDNative

final class GitHubAuthPhaseCopyTests: XCTestCase {
    func testEveryShellLocaleHasCompleteDeviceAndRepositoryCopy() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(GitHubAuthPhaseCopy.supportedLocales, locales)
        for locale in locales {
            XCTAssertTrue(GitHubAuthPhaseCopy.isComplete(locale), locale)
            for key in GitHubAuthPhaseCopy.Key.allCases {
                let text = GitHubAuthPhaseCopy.text(key, locale)
                XCTAssertFalse(text.isEmpty)
                if locale != "en" {
                    XCTAssertNotEqual(text, GitHubAuthPhaseCopy.text(key, "en"), "\(locale) \(key)")
                }
            }
            XCTAssertTrue(GitHubAuthPhaseCopy.text(.challenge, locale).contains("github.com"))
            XCTAssertTrue(GitHubAuthPhaseCopy.text(.authorize, locale).contains("github.com"))
        }
    }

    func testCoreSecurityMessagingAndPublicRepositoryScopeStayExplicit() {
        let challenge = GitHubAuthPhaseCopy.text(.challenge, "en")
        XCTAssertTrue(challenge.contains("Do not share it"))
        XCTAssertTrue(challenge.contains("a code sent by anyone else"))
        let chinese = GitHubAuthPhaseCopy.text(.challenge, "zh-Hans")
        XCTAssertTrue(chinese.contains("不要分享"))
        XCTAssertTrue(chinese.contains("不要输入他人"))
        XCTAssertTrue(GitHubAuthPhaseCopy.text(.loadRepositories, "zh-Hans").contains("公开仓库"))
        XCTAssertTrue(GitHubAuthPhaseCopy.text(.recentOnly, "fr").contains("dépôts publics"))
        XCTAssertEqual(GitHubAuthPhaseCopy.text(.verified, "fr"), "Identité GitHub vérifiée")
        XCTAssertEqual(GitHubAuthPhaseCopy.text(.expiredSession, "en"), "The local session has expired.")
    }

    func testSecurityFailureMappingDoesNotOverstateAuthentication() {
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .unexpectedPermissions), .extraPermissions)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .protectedStorage), .protectedStorage)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .unauthorized), .invalidSession)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .refused), .refused)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .expired), .expired)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .invalidConfiguration), .invalidConfiguration)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .invalidResponse), .invalidResponse)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .unavailable), .unavailable)
        XCTAssertEqual(GitHubAuthPhaseCopy.key(for: .network), .unavailable)
        XCTAssertTrue(GitHubAuthPhaseCopy.text(.protectedStorage, "en").contains("No connection has been confirmed"))
    }
}
