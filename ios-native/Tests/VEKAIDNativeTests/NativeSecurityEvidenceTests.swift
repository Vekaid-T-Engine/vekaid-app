import XCTest
@testable import VEKAIDNative

final class NativeSecurityEvidenceTests: XCTestCase {
    func testReportedCountsDoNotTurnAWorkflowFailureIntoAPass() {
        XCTAssertEqual(NativeSecurityEvidence.date, "2026-11-28")
        XCTAssertEqual(NativeSecurityEvidence.urls, 23)
        XCTAssertEqual(NativeSecurityEvidence.passedRules, 58)
        XCTAssertEqual(NativeSecurityEvidence.warnings, 10)
        XCTAssertEqual(NativeSecurityEvidence.failedRules, 0)
        XCTAssertFalse(NativeSecurityEvidence.workflowSucceeded)
        XCTAssertEqual(NativeSecurityEvidence.workflowExitCode, 2)
    }

    func testEvidenceLinksAreFixedHTTPSDestinationsAndReviewListIsComplete() {
        let expected = ["/actions/runs/46116826789", "/actions", "/pull/103"]
        XCTAssertEqual(NativeSecurityEvidence.EvidenceLink.allCases.map(\.path), expected)
        for link in NativeSecurityEvidence.EvidenceLink.allCases {
            XCTAssertEqual(link.url?.scheme, "https")
            XCTAssertEqual(link.url?.host, "github.com")
            XCTAssertNil(link.url?.user)
            XCTAssertTrue(link.url?.path.hasPrefix("/Vekaid-T-Engine/vekaid-app/") ?? false)
        }
        XCTAssertEqual(NativeSecurityEvidence.ReviewItem.allCases.map(\.rawValue),
                       ["CSP", "Anti-clickjacking", "X-Content-Type-Options", "Permissions-Policy", "Cache", "Private IP disclosure"])
    }
}
