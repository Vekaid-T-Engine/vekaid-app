import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeThreadPortfolioTests: XCTestCase {
    func testThreadScopeRequiresExactLinksAndPreservesOrder() {
        let mission = "vekaid-mission:" + UUID().uuidString
        let lesson = "vekaid-lesson:7"
        let rows = [mission, lesson + "0", "", lesson].enumerated().map { index, ref in
            NativeSkillEvidence(id: String(index), skill: .linux, source: .lab,
                                proof: "Lab", ref: ref, createdAt: "2026-12-29")
        }
        XCTAssertEqual(NativeEvidenceRegister.filtered(rows, references: nil), rows)
        XCTAssertTrue(NativeEvidenceRegister.filtered(rows, references: []).isEmpty)
        XCTAssertEqual(NativeEvidenceRegister.filtered(rows, references: [lesson, mission]), [rows[0], rows[3]])
    }
}
