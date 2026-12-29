import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademySessionTests: XCTestCase {
    func testSessionOrdersUniqueQuestionsAndDoesNotAdvanceBeforeSave() throws {
        let index = try AcademyCatalog.index()
        let lessons = Array(try AcademyCatalog.language("fr", index: index).lessons.prefix(3))
        var session = AcademySession(lessons: [lessons[0], lessons[1], lessons[0], lessons[2]], startingAt: 1)
        XCTAssertEqual(session.lessons.map(\.id), [1, 2, 0])
        session.advance()
        XCTAssertEqual(session.current?.id, 1)
        XCTAssertTrue(session.recordSavedAnswer(correct: false))
        XCTAssertFalse(session.recordSavedAnswer(correct: true))
        session.advance()
        XCTAssertEqual(session.current?.id, 2)
        XCTAssertTrue(session.recordSavedAnswer(correct: true))
        session.advance()
        XCTAssertEqual(session.current?.id, 0)
        XCTAssertTrue(session.recordSavedAnswer(correct: true))
        session.advance()
        XCTAssertTrue(session.finished)
        XCTAssertNil(session.current)
        XCTAssertEqual(session.answeredCount, 3)
        XCTAssertEqual(session.correctCount, 2)
        XCTAssertEqual(session.wrongIDs, [1])
    }

    func testDailyQueueContainsOnlyDueQuestionsAndSnapshotKeepsWrongFromReappearing() throws {
        let index = try AcademyCatalog.index()
        let lessons = Array(try AcademyCatalog.language("fr", index: index).lessons.prefix(3))
        let now = Date()
        let progress = AcademyProgress(reviews: [0: AcademyReview.answer(correct: true, prior: nil, now: now)])
        var session = AcademySession(lessons: AcademySession.daily(lessons: lessons, progress: progress))
        XCTAssertEqual(session.lessons.map(\.id), [1, 2])
        XCTAssertTrue(session.recordSavedAnswer(correct: false))
        session.advance()
        XCTAssertEqual(session.current?.id, 2)
        XCTAssertTrue(session.recordSavedAnswer(correct: true))
        session.advance()
        XCTAssertEqual(session.answeredCount, 2)
        XCTAssertTrue(session.finished)
    }

    func testAdaptiveQueuePrioritizesPastMistakesThenRoleAndRetainsOtherCards() throws {
        let index = try AcademyCatalog.index()
        let lessons = Array(try AcademyCatalog.language("fr", index: index).lessons.prefix(4))
        let now = Date()
        let previous = now.addingTimeInterval(-172_800)
        let wrong = AcademyReview.answer(correct: false, prior: nil, now: previous)
        let today = AcademyReview.answer(correct: true, prior: nil, now: now)
        let progress = AcademyProgress(reviews: [lessons[2].id: wrong, lessons[3].id: today])
        XCTAssertEqual(progress.adaptiveDailyQueue(in: lessons, preferredIDs: [lessons[1].id], now: now).map(\.id),
                       [lessons[2].id, lessons[1].id, lessons[0].id])
    }

    func testNetworkingBankHasFortyNineDistinctOriginalQuestionsAndStableLocaleIDs() throws {
        let fr = try XCTUnwrap(AcademyPracticeBank.domains(locale: "fr").first)
        let en = try XCTUnwrap(AcademyPracticeBank.domains(locale: "en").first)
        XCTAssertEqual(fr.id, "networking")
        XCTAssertEqual(fr.questions.count, 49)
        XCTAssertEqual(en.questions.count, 49)
        XCTAssertEqual(fr.questions.map(\.id), Array(1000..<1049))
        XCTAssertEqual(fr.questions.map(\.id), en.questions.map(\.id))
        XCTAssertEqual(Set(fr.questions.map(\.question)).count, 49)
        XCTAssertEqual(Set(en.questions.map(\.question)).count, 49)
        XCTAssertEqual(try AcademyPracticeBank.domains(locale: "zh-Hans").first?.questions.map(\.id), fr.questions.map(\.id))
        XCTAssertNotEqual(fr.questions[0].question, en.questions[0].question)
    }

    func testNewQuestionProgressAndExistingLessonSurviveReadAndNativeBackup() throws {
        let index = try AcademyCatalog.index()
        let scratch = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = scratch.appendingPathComponent("progress-v1.json")
        defer { try? FileManager.default.removeItem(at: scratch) }
        let now = Date()
        let correct = AcademyReview.answer(correct: true, prior: nil, now: now)
        let wrong = AcademyReview.answer(correct: false, prior: nil, now: now)
        let original = AcademyProgress(reviews: [0: correct, 1000: correct, 1001: wrong])
        try original.write(at: url)
        XCTAssertEqual(try AcademyProgress.read(at: url), original)
        let data = try AcademyNativeBackup.encode(original, catalogue: index)
        let imported = try AcademyNativeBackup.plan(data, current: AcademyProgress(reviews: [0: correct]), catalogue: index)
        XCTAssertEqual(imported.proposed, original)
        XCTAssertEqual(imported.reviewAdditions, 2)
    }
}
