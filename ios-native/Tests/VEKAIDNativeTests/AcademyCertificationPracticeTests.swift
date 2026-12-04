import XCTest
@testable import VEKAIDNative

final class AcademyCertificationPracticeTests: XCTestCase {
    func testFabricUsesMicrosoftLearnAndKeepsPaidExamSeparateFromPreparation() throws {
        let index = try AcademyCatalog.index()
        let item = try XCTUnwrap(index.certifications.first { $0.id == "dp700" })
        XCTAssertEqual(item.type, "paid")
        XCTAssertEqual(item.url.absoluteString,
            "https://learn.microsoft.com/en-us/credentials/certifications/fabric-data-engineer-associate/")
        XCTAssertEqual(item.preparationURL?.absoluteString,
            "https://learn.microsoft.com/en-us/training/courses/dp-700t00")
        XCTAssertEqual(item.studyGuideURL?.absoluteString,
            "https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/dp-700")
        XCTAssertEqual(AcademyLanguage.officialExamGuideLocales, Set(index.locales))
        for code in index.locales {
            let language = try AcademyCatalog.language(code, index: index)
            XCTAssertTrue(language.matches("dp700", in: [item.id]))
            for label in [item.note, "Ouvrir la formation officielle"] {
                XCTAssertNotNil(language.ui[label], code)
                if code != "fr" { XCTAssertNotEqual(language.text(label), label, code) }
            }
            XCTAssertEqual(AcademyCertificationPractice.lessons(for: item, in: language).map(\.id),
                           [35, 41, 45, 48])
        }
    }

    func testTopicsResolveToStableExistingLessonsAcrossSixteenLocales() throws {
        let index = try AcademyCatalog.index()
        XCTAssertEqual(index.certifications.count, 39)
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
