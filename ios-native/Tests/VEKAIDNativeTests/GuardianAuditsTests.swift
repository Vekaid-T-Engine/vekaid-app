import Foundation
import XCTest
@testable import VEKAIDNative

final class GuardianAuditsTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func row(_ id: Int, branch: String = "main", event: String = "push",
                     status: String = "completed", conclusion: String = "success",
                     delta: TimeInterval = -3_600) -> [String: Any] {
        ["id": id, "head_branch": branch, "event": event, "status": status, "conclusion": conclusion,
         "head_sha": String(repeating: "5", count: 40),
         "updated_at": ISO8601DateFormatter().string(from: now.addingTimeInterval(delta)),
         "html_url": "https://invalid.example/untrusted"]
    }

    private func pack(_ rows: [[String: Any]]) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["workflow_runs": rows])
    }

    func testRealFilterContractAndStableStatusCounts() throws {
        let input = try pack([row(1, delta: -4_000), row(2, branch: "feature", conclusion: "timed_out"),
                              row(3, event: "pull_request", status: "queued", delta: -500),
                              row(4, conclusion: "neutral", delta: -4_000)])
        let result = try GuardianAuditSource.decode(input, now: now)
        XCTAssertEqual(result.audits.map(\.id), [3, 2, 4, 1])
        XCTAssertEqual(result.latestMain?.id, 4)
        XCTAssertEqual(result.passed, 1)
        XCTAssertEqual(result.failed, 1)
        XCTAssertEqual(result.other, 2)
        XCTAssertEqual(result.audits.first?.link?.absoluteString,
                       "https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/3")
    }

    func testAuditAndFetchDatesRemainSeparate() throws {
        let result = try GuardianAuditSource.decode(pack([row(1, delta: -37 * 3600)]), now: now)
        XCTAssertEqual(result.checkedAt, now)
        XCTAssertEqual(result.latestMain?.updatedAt, now.addingTimeInterval(-37 * 3600))
    }

    func testEmptyIsLegitimateButMalformedIsNotEmpty() throws {
        XCTAssertTrue(try GuardianAuditSource.decode(pack([]), now: now).audits.isEmpty)
        XCTAssertThrowsError(try GuardianAuditSource.decode(Data("{}".utf8), now: now))
        XCTAssertThrowsError(try GuardianAuditSource.decode(pack([row(0)]), now: now))
        XCTAssertThrowsError(try GuardianAuditSource.decode(pack([row(1), row(1)]), now: now))
        XCTAssertThrowsError(try GuardianAuditSource.decode(pack([row(1, branch: "f\u{202E}main")]), now: now))
        XCTAssertThrowsError(try GuardianAuditSource.decode(pack([row(1, delta: 301)]), now: now))
    }

    func testBoundsAndNoUnexpectedMain() throws {
        XCTAssertThrowsError(try GuardianAuditSource.decode(Data(count: 1_000_001), now: now))
        XCTAssertThrowsError(try GuardianAuditSource.decode(pack((1...11).map { row($0) }), now: now))
        let result = try GuardianAuditSource.decode(pack([row(1, event: "pull_request_target")]), now: now)
        XCTAssertNil(result.latestMain)
    }

    func testHTTPErrorClassificationAndContentLimits() throws {
        try GuardianAuditSource.validateHTTP(status: 200, bytes: -1,
                                            rateRemaining: nil, mediaType: "application/json")
        for code in [429, 403] {
            XCTAssertThrowsError(try GuardianAuditSource.validateHTTP(status: code,
                bytes: -1, rateRemaining: "0", mediaType: "application/json")) {
                XCTAssertEqual($0 as? GuardianAuditSource.Failure, .rateLimited)
            }
        }
        XCTAssertThrowsError(try GuardianAuditSource.validateHTTP(status: 200,
            bytes: 1_000_001, rateRemaining: nil, mediaType: "application/json"))
        XCTAssertThrowsError(try GuardianAuditSource.validateHTTP(status: 200,
            bytes: 100, rateRemaining: nil, mediaType: "text/html"))
        XCTAssertThrowsError(try GuardianAuditSource.validateHTTP(status: 302,
            bytes: 100, rateRemaining: nil, mediaType: "application/json"))
    }
}
