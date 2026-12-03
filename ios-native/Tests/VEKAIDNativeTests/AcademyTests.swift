import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyTests: XCTestCase {
    func testBundleContainsRealStableCurriculumForEveryLanguage() throws {
        let index = try AcademyCatalog.index()
        XCTAssertEqual(index.sourceCommit, "4ed08898fbc87f2257c5e3621ca41d09aff8dbe5")
        XCTAssertEqual(index.lessonCount, 49)
        XCTAssertEqual(index.certifications.count, 38)
        XCTAssertEqual(index.careers.count, 5)
        for code in index.locales {
            let language = try AcademyCatalog.language(code, index: index)
            XCTAssertEqual(language.lessons.count, 49, code)
            XCTAssertEqual(language.lessons.map(\.id), Array(0..<49), code)
            XCTAssertTrue(language.lessons.allSatisfy { $0.correct != $0.incorrect }, code)
            XCTAssertTrue(language.results("DNS").contains { $0.id == 0 }, code)
        }
        let chinese = try AcademyCatalog.language("zh-Hans", index: index)
        XCTAssertTrue(chinese.lessons.allSatisfy { $0.source == "authored" })
        XCTAssertNotEqual(chinese.lessons[0].title, "Diagnostic méthodique")
    }

    func testLanguageResolutionRespectsUnsupportedTraditionalChinese() throws {
        let locales = try AcademyCatalog.index().locales
        XCTAssertEqual(AcademyCatalog.preferredLocale("ar_SA", supported: locales), "ar")
        XCTAssertEqual(AcademyCatalog.preferredLocale("zh_CN", supported: locales), "zh-Hans")
        XCTAssertEqual(AcademyCatalog.preferredLocale("zh-Hant-HK", supported: locales), "fr")
        XCTAssertEqual(AcademyCatalog.preferredLocale("zz", supported: locales), "fr")
    }

    func testReviewCadenceAndIncorrectAnswerReset() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var record: AcademyReview?
        for days in [1, 3, 7, 14, 30, 30] {
            record = AcademyReview.answer(correct: true, prior: record, now: now)
            XCTAssertEqual(record?.due.timeIntervalSince(now), Double(days * 86_400))
        }
        let wrong = AcademyReview.answer(correct: false, prior: record, now: now)
        XCTAssertEqual(wrong.due, now)
        XCTAssertEqual(wrong.streak, 0)
        XCTAssertEqual(AcademyReview.answer(correct: true, prior: wrong, now: now).streak, 1)
    }

    func testProgressRoundTripAndRejectionPreservesOriginalBytes() throws {
        let scratch = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = scratch.appendingPathComponent("progress-v1.json")
        defer { try? FileManager.default.removeItem(at: scratch) }
        XCTAssertTrue(try AcademyProgress.read(at: url).reviews.isEmpty)
        let review = AcademyReview.answer(correct: true, prior: nil, now: Date())
        try AcademyProgress(reviews: [48: review], certifications: ["ad": .doing]).write(at: url)
        let recovered = try AcademyProgress.read(at: url)
        XCTAssertEqual(recovered.reviews[48], review)
        XCTAssertEqual(recovered.certifications["ad"], .doing)
        let damaged = Data("{\"schema\":99}".utf8)
        try damaged.write(to: url)
        XCTAssertThrowsError(try AcademyProgress.read(at: url))
        XCTAssertEqual(try Data(contentsOf: url), damaged)
        XCTAssertThrowsError(try AcademyProgress(schema: 99).write(at: url))
        XCTAssertEqual(try Data(contentsOf: url), damaged)
    }
}
