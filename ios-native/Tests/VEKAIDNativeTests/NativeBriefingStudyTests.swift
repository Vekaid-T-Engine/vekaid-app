import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeBriefingStudyTests: XCTestCase {
    func testOnlySourceBackedSectionsAndSummaryCanProduceQuestions() {
        let valid = NativeBriefingSection(heading: "Contexte", body: "Explication présente dans la source.")
        let blankHeading = NativeBriefingSection(heading: "  ", body: "Corps orphelin.")
        let blankBody = NativeBriefingSection(heading: "Titre orphelin", body: "\n\t")
        let content = NativeBriefingContent(title: "Titre", category: "Tests", summary: "Résumé source",
                                            sections: [valid, blankHeading, blankBody], language: "fr")
        XCTAssertEqual(content.groundedSections.count, 1)
        XCTAssertEqual(content.groundedSections.first?.heading, "Contexte")
        XCTAssertEqual(content.groundedSummary, "Résumé source")
        XCTAssertTrue(content.hasGroundedContent)

        let empty = NativeBriefingContent(title: "Titre", category: "Tests", summary: "   ",
                                          sections: [blankHeading, blankBody], language: "fr")
        XCTAssertTrue(empty.groundedSections.isEmpty)
        XCTAssertNil(empty.groundedSummary)
        XCTAssertFalse(empty.hasGroundedContent)
    }

    func testSectionIndicesRemainStableWhenUnusableSectionsAreSkipped() {
        let sections = [
            NativeBriefingSection(heading: "Un", body: "Première réponse."),
            NativeBriefingSection(heading: "Deux", body: " "),
            NativeBriefingSection(heading: "Trois", body: "Troisième réponse.")
        ]
        let content = NativeBriefingContent(title: "Titre", category: "Tests", summary: "Résumé",
                                            sections: sections, language: "fr")
        let indices = content.sections.indices.filter { content.sections[$0].isValid }
        XCTAssertEqual(indices, [0, 2])
        XCTAssertEqual(indices.map { content.sections[$0].heading }, ["Un", "Trois"])
    }
}
