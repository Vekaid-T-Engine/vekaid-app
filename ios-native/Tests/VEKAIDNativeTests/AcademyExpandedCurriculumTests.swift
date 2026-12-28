import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyExpandedCurriculumTests: XCTestCase {
    func testAllCertificationAndCareerRoutesHaveAvailableContent() throws {
        let index = try AcademyCatalog.index()
        let domains = try AcademyPracticeBank.domains(locale: "fr")
        let available = Set(domains.map(\.id))
        XCTAssertEqual(domains.count, 39)
        XCTAssertEqual(index.certifications.count, 39)
        for certification in index.certifications {
            let ids = AcademyPracticeBank.relatedDomains(for: certification)
            XCTAssertFalse(ids.isEmpty, certification.id)
            XCTAssertTrue(ids.isSubset(of: available), certification.id)
            XCTAssertGreaterThanOrEqual(domains.filter { ids.contains($0.id) }.flatMap(\.questions).count, 20, certification.id)
        }
        for career in index.careers {
            let ids = AcademyPracticeBank.careerDomains(career.id)
            XCTAssertFalse(ids.isEmpty)
            XCTAssertTrue(ids.isSubset(of: available))
        }
    }

    func testTopicSelectionLimitsQuestionsAndCanReturnToAll() throws {
        let index = try AcademyCatalog.index()
        let core = try AcademyCatalog.language("fr", index: index).lessons
        let domains = try AcademyPracticeBank.domains(locale: "fr")
        let all = AcademyPracticeBank.quizPool(core: core, domains: domains, selected: [])
        XCTAssertEqual(all.map(\.id), (core + domains.flatMap(\.questions)).map(\.id))
        let chosen: Set<String> = ["networking", "support"]
        let pool = AcademyPracticeBank.quizPool(core: core, domains: domains, selected: chosen)
        let expected = domains.filter { chosen.contains($0.id) }.flatMap(\.questions)
        XCTAssertEqual(pool.map(\.id), expected.map(\.id))
        for size in [10, 20, 50] {
            let mix = AcademyPracticeBank.mixed(lessons: pool, progress: AcademyProgress(), limit: size)
            XCTAssertEqual(Set(mix.map(\.id)).count, size)
            XCTAssertEqual(Set(mix.map(\.topic)).count, 2)
        }
        let short = AcademyPracticeBank.quizPool(core: core, domains: domains, selected: ["python"])
        XCTAssertEqual(AcademyPracticeBank.mixed(lessons: short, progress: AcademyProgress(), limit: 50).count, 11)
        XCTAssertTrue(AcademyPracticeBank.quizPool(core: core, domains: domains, selected: ["unavailable"]).isEmpty)
    }

    func testPracticeBrowserCopyCoversCatalogLocales() throws {
        for locale in try AcademyCatalog.index().locales {
            XCTAssertTrue(AcademyBrowserCopy.complete(locale), locale)
        }
    }

    func testMixedQuizUsesUniqueUnseenCardsBeforeDueReviews() throws {
        let index = try AcademyCatalog.index()
        let core = try AcademyCatalog.language("fr", index: index).lessons
        let all = core + (try AcademyPracticeBank.domains(locale: "fr")).flatMap(\.questions)
        XCTAssertEqual(all.count, 554)
        let now = Date()
        let reviewed = AcademyReview.answer(correct: false, prior: nil, now: now)
        let progress = AcademyProgress(reviews: [all[0].id: reviewed])
        let first = AcademyPracticeBank.mixed(lessons: all, progress: progress, limit: 50, now: now)
        XCTAssertEqual(first.count, 50)
        XCTAssertEqual(Set(first.map(\.id)).count, 50)
        XCTAssertFalse(first.contains { $0.id == all[0].id })
        XCTAssertGreaterThan(Set(first.map(\.topic)).count, 10)
        let allMixed = AcademyPracticeBank.mixed(lessons: all, progress: progress, limit: 1_000, now: now)
        XCTAssertEqual(allMixed.count, 554)
        XCTAssertEqual(Set(allMixed.map(\.id)), Set(all.map(\.id)))
        XCTAssertEqual(allMixed.last?.id, all[0].id)
        XCTAssertTrue(AcademyPracticeBank.mixed(lessons: all, progress: progress, limit: 0).isEmpty)
    }
}
