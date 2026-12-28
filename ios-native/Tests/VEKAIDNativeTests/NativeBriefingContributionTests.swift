import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeBriefingContributionTests: XCTestCase {
    private func article(category: String, contributor: String? = nil) throws -> NativeBriefingArticle {
        var fields = ["title": "Sample", "category": category, "source": "Public source",
                      "date": "2026-12-28", "summary": "Sample summary", "url": "https://example.org/news"]
        fields["contributor"] = contributor
        return try JSONDecoder().decode(NativeBriefingArticle.self, from: JSONSerialization.data(withJSONObject: fields))
    }

    func testDotAttributionAndAIScopeAreIndependent() throws {
        let dotAI = try article(category: "Intelligence artificielle", contributor: "Dot")
        let dotSystems = try article(category: "Systèmes", contributor: "Dot")
        let publicAI = try article(category: "IA")
        XCTAssertTrue(dotAI.isDot && dotAI.isAI)
        XCTAssertTrue(dotSystems.isDot && !dotSystems.isAI)
        XCTAssertTrue(!publicAI.isDot && publicAI.isAI)
        XCTAssertFalse(try article(category: "Cloud").isDot)
    }

    func testLegacyEditionWithoutContributorStillDecodes() throws {
        let legacy = try article(category: "Cloud")
        XCTAssertNil(legacy.contributor)
        XCTAssertFalse(legacy.isAI)
    }
}
