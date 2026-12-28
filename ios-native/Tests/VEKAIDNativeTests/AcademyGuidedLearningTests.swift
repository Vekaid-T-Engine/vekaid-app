import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyGuidedLearningTests: XCTestCase {
    func testDailyRestartAndLocalMidnightKeepStoredHistory() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = calendar.startOfDay(for: Date()).addingTimeInterval(3600)
        let lessons = Array(try AcademyCatalog.language("fr", index: AcademyCatalog.index()).lessons.prefix(3))
        let yesterday = now.addingTimeInterval(-86_400)
        let oldReview = AcademyReview.answer(correct: true, prior: nil, now: yesterday)
        let recent = AcademyReview.answer(correct: false, prior: nil, now: now)
        var progress = AcademyProgress(reviews: [lessons[0].id: oldReview, lessons[1].id: recent], certifications: ["sample": .done])
        XCTAssertEqual(progress.studiedToday(in: lessons, now: now, calendar: calendar).map(\.id), [lessons[1].id])
        let old = progress
        progress.restartDaily(now: now.addingTimeInterval(1))
        let restarted = now.addingTimeInterval(2)
        XCTAssertTrue(progress.studiedToday(in: lessons, now: restarted, calendar: calendar).isEmpty)
        XCTAssertEqual(progress.dailyQueue(in: lessons, now: restarted, calendar: calendar).map(\.id), lessons.map(\.id))
        XCTAssertEqual(progress.reviews, old.reviews)
        XCTAssertEqual(progress.certifications, old.certifications)
        progress.reviews[lessons[0].id] = AcademyReview.answer(correct: true, prior: oldReview, now: restarted)
        XCTAssertEqual(progress.studiedToday(in: lessons, now: restarted, calendar: calendar).count, 1)
        let nextDay = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: now))
        XCTAssertTrue(progress.studiedToday(in: lessons, now: nextDay, calendar: calendar).isEmpty)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try progress.write(at: url)
        XCTAssertEqual(try AcademyProgress.read(at: url), progress)
        // Older progress files lack the optional daily marker.
        var raw = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        raw.removeValue(forKey: "dailyResetAt")
        try JSONSerialization.data(withJSONObject: raw).write(to: url)
        XCTAssertNil(try AcademyProgress.read(at: url).dailyResetAt)
    }

    func testResetOnLastAnswerKeepsHistoryButClearsDayAndAllowsRetry() throws {
        let now = Date()
        let lessons = try AcademyCatalog.language("fr", index: AcademyCatalog.index()).lessons
        let first = try XCTUnwrap(lessons.first)
        let answer = AcademyReview.answer(correct: false, prior: nil, now: now)
        var progress = AcademyProgress(reviews: [first.id: answer])
        XCTAssertEqual(progress.studiedToday(in: lessons, now: now).map(\.id), [first.id])
        XCTAssertEqual(progress.dailyQueue(in: lessons, now: now).count, lessons.count - 1)
        progress.restartDaily(now: now)
        XCTAssertEqual(progress.reviews[first.id], answer)
        XCTAssertTrue(progress.studiedToday(in: lessons, now: now).isEmpty)
        XCTAssertEqual(progress.dailyQueue(in: lessons, now: now).count, lessons.count)
    }

    func testExpandedCorpusIsBilingualAndKeepsExistingIDs() throws {
        let fr = try AcademyPracticeBank.domains(locale: "fr")
        let en = try AcademyPracticeBank.domains(locale: "en")
        XCTAssertEqual(fr.count, 39)
        XCTAssertEqual(fr.flatMap(\.questions).count, 505)
        XCTAssertEqual(fr.flatMap(\.questions).map(\.id), en.flatMap(\.questions).map(\.id))
        XCTAssertEqual(fr.first?.questions.map(\.id), Array(1000..<1049))
        XCTAssertEqual(Set(fr.flatMap(\.questions).map(\.id)).count, 505)
        XCTAssertTrue(Set(6100...6120).isSubset(of: Set(fr.flatMap(\.questions).map(\.id))))
        XCTAssertTrue(AcademyPracticeBank.relatedDomains(query: "Linux").contains("linux"))
    }
}
