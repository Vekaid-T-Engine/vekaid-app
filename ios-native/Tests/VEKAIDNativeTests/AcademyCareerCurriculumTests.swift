import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyCareerCurriculumTests: XCTestCase {
    func testEveryPublishedPathOpensOrderedExistingLessonsInAllSixteenLocales() throws {
        let catalogue = try AcademyCatalog.index()
        XCTAssertEqual(catalogue.locales.count, 16)
        XCTAssertEqual(catalogue.careers.count, 5)
        for tag in catalogue.locales {
            let language = try AcademyCatalog.language(tag, index: catalogue)
            let sequences = catalogue.careers.map { AcademyCareerCurriculum.lessons(for: $0, in: language).map(\.id) }
            XCTAssertEqual(Set(sequences).count, 5, tag)
            for (career, sequence) in zip(catalogue.careers, sequences) {
                XCTAssertGreaterThanOrEqual(sequence.count, 5, "\(tag): \(career.name)")
                XCTAssertEqual(sequence.count, Set(sequence).count, tag)
                XCTAssertTrue(sequence.allSatisfy { (0..<catalogue.lessonCount).contains($0) }, tag)
            }
        }
    }

    func testCloudDevOpsDoesNotDependOnUnmatchedDockerQuery() throws {
        let catalogue = try AcademyCatalog.index()
        let french = try AcademyCatalog.language("fr", index: catalogue)
        let cloud = try XCTUnwrap(catalogue.careers.first { $0.id == 2 })
        XCTAssertEqual(cloud.query, "Docker")
        let linked = AcademyCareerCurriculum.lessons(for: cloud, in: french)
        XCTAssertEqual(linked.map(\.id), [3, 8, 19, 20, 9, 48])
        XCTAssertTrue(linked.contains { $0.title.contains("rollback") })
    }

    func testUnknownPathDoesNotInventLessons() throws {
        let catalogue = try AcademyCatalog.index()
        let language = try AcademyCatalog.language("ar", index: catalogue)
        let unknown = AcademyCareer(id: 99, name: "Unknown", skills: "", practice: "", query: "Linux")
        XCTAssertTrue(AcademyCareerCurriculum.lessons(for: unknown, in: language).isEmpty)
    }
}
