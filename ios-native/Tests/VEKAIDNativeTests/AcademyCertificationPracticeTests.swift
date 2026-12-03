import XCTest
@testable import VEKAIDNative

final class AcademyCertificationPracticeTests: XCTestCase {
    func testTopicsResolveToStableExistingLessonsAcrossSixteenLocales() throws {
        let index = try AcademyCatalog.index()
        XCTAssertEqual(index.certifications.count, 38)
        XCTAssertEqual(index.locales.count, 16)
        let french = try AcademyCatalog.language("fr", index: index)
        for id in index.locales {
            let language = try AcademyCatalog.language(id, index: index)
            for entry in index.certifications {
                let related = AcademyCertificationPractice.lessons(for: entry, in: language)
                let ids = related.map(\.id)
                XCTAssertEqual(ids, AcademyCertificationPractice.lessons(for: entry, in: french).map(\.id))
                XCTAssertEqual(ids.count, Set(ids).count)
                XCTAssertEqual(ids.isEmpty, ["Python", "HTML"].contains(entry.query), "\(id), \(entry.id)")
                XCTAssertTrue(related.allSatisfy { !$0.title.isEmpty })
            }
        }
    }

    func testWindowsAndProviderSpecificPathsWithoutInventingCourseContent() throws {
        let index = try AcademyCatalog.index()
        let french = try AcademyCatalog.language("fr", index: index)
        func ids(_ id: String) throws -> [Int] {
            let certification = try XCTUnwrap(index.certifications.first { $0.id == id })
            return AcademyCertificationPractice.lessons(for: certification, in: french).map(\.id)
        }
        XCTAssertEqual(try ids("windows-server"), [0, 5, 29])
        XCTAssertEqual(try ids("aws"), [19, 20, 21])
        XCTAssertEqual(try ids("az900"), [22, 23, 24, 9])
        XCTAssertTrue(try ids("fcc-web").isEmpty)
        XCTAssertTrue(try ids("stanford").isEmpty)
    }
}
