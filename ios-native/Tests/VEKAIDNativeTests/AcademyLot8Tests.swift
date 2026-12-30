import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyLot8Tests: XCTestCase {
    func testResumePreservesSavedQuestionOrderAndRejectsMismatchedCheckpoint() throws {
        let index = try AcademyCatalog.index()
        let lessons = Array(try AcademyCatalog.language("fr", index: index).lessons.prefix(4))
        var session = AcademySession(lessons: lessons)
        let first = try XCTUnwrap(session.current)
        let now = Date(timeIntervalSince1970: 1_798_142_400)
        let wrong = AcademyReview.answer(correct: false, prior: nil, now: now)
        XCTAssertTrue(session.recordSavedAnswer(correct: false))
        let checkpoint = session.checkpoint(review: wrong)
        XCTAssertTrue(checkpoint.valid)

        // Restoring must replay the checkpoint order even if the catalogue is passed in another order.
        var restored = try XCTUnwrap(AcademySession(lessons: Array(lessons.reversed()), checkpoint: checkpoint))
        XCTAssertEqual(restored.lessons.map(\.id), checkpoint.lessonIDs)
        XCTAssertEqual(restored.current?.id, first.id)
        XCTAssertEqual(restored.correctFirst, checkpoint.correctFirst)
        XCTAssertEqual(restored.answeredCount, 1)
        XCTAssertEqual(restored.correctCount, 0)
        XCTAssertEqual(restored.wrongIDs, [first.id])
        XCTAssertTrue(restored.canAdvance)

        // The answer already saved in the checkpoint is never counted twice after restoration.
        XCTAssertFalse(restored.recordSavedAnswer(correct: true))
        XCTAssertEqual(restored.answeredCount, 1)
        XCTAssertEqual(restored.correctCount, 0)
        XCTAssertEqual(restored.wrongIDs, [first.id])
        XCTAssertEqual(restored.checkpoint(review: wrong), checkpoint)

        // A checkpoint whose question disappears from the catalogue fails closed.
        XCTAssertNil(AcademySession(lessons: Array(lessons.dropFirst()), checkpoint: checkpoint))

        // A checkpoint claiming an unanswered question as wrong is rejected.
        let invalid = AcademyDailyCheckpoint(lessonIDs: checkpoint.lessonIDs,
                                             correctFirst: checkpoint.correctFirst,
                                             position: checkpoint.position,
                                             answeredCount: checkpoint.answeredCount,
                                             wrongIDs: [lessons[2].id],
                                             finished: false, currentReview: wrong)
        XCTAssertFalse(invalid.valid)
        XCTAssertNil(AcademySession(lessons: lessons, checkpoint: invalid))
    }

    func testResumeAfterAdvanceAndFinishedCheckpointStayReadOnly() throws {
        let index = try AcademyCatalog.index()
        let lessons = Array(try AcademyCatalog.language("fr", index: index).lessons.prefix(2))
        var session = AcademySession(lessons: lessons)

        XCTAssertTrue(session.recordSavedAnswer(correct: true))
        session.advance()
        XCTAssertTrue(session.recordSavedAnswer(correct: false))
        session.advance()
        XCTAssertTrue(session.finished)
        let checkpoint = session.checkpoint(review: nil)
        XCTAssertTrue(checkpoint.valid)

        let finished = try XCTUnwrap(AcademySession(lessons: lessons, checkpoint: checkpoint))
        XCTAssertNil(finished.current)
        XCTAssertFalse(finished.canAdvance)
        XCTAssertEqual(finished.answeredCount, 2)
        XCTAssertEqual(finished.correctCount, 1)
        XCTAssertEqual(finished.wrongIDs, [lessons[1].id])
        var mutable = finished
        XCTAssertFalse(mutable.recordSavedAnswer(correct: true))
        XCTAssertEqual(mutable.answeredCount, 2)
        XCTAssertEqual(mutable.correctCount, 1)

        // Restoring the state after an advance keeps the saved score without replaying the answer.
        var intermediate = AcademySession(lessons: lessons)
        XCTAssertTrue(intermediate.recordSavedAnswer(correct: true))
        intermediate.advance()
        let pending = try XCTUnwrap(AcademySession(lessons: lessons,
                                                   checkpoint: intermediate.checkpoint(review: nil)))
        XCTAssertEqual(pending.current?.id, lessons[1].id)
        XCTAssertFalse(pending.canAdvance)
        XCTAssertEqual(pending.answeredCount, 1)
        XCTAssertEqual(pending.correctCount, 1)
        var pendingMutable = pending
        XCTAssertTrue(pendingMutable.recordSavedAnswer(correct: false))
        XCTAssertFalse(pendingMutable.recordSavedAnswer(correct: true))
        XCTAssertEqual(pendingMutable.correctCount, 1)
        XCTAssertEqual(pendingMutable.wrongIDs, [lessons[1].id])
        pendingMutable.advance()
        XCTAssertTrue(pendingMutable.finished)
    }

    func testAvailableTimeAndLevelUseOneConsistentSessionSizeContract() {
        for (minutes, capacity) in [(5, 2), (10, 3), (15, 5), (30, 10), (0, 5), (-5, 5)] {
            XCTAssertEqual(AcademyPracticeBank.sessionSize(minutes: minutes), capacity, "\(minutes) min")
            XCTAssertEqual(AcademyPracticeBank.personalizedSessionSize(minutes: minutes, level: ""), capacity)
            XCTAssertEqual(AcademyPracticeBank.personalizedSessionSize(minutes: minutes, level: "some"), capacity)
            XCTAssertEqual(AcademyPracticeBank.personalizedSessionSize(minutes: minutes, level: "experienced"), capacity)
            XCTAssertEqual(AcademyPracticeBank.personalizedSessionSize(minutes: minutes, level: "new"),
                           min(capacity, 3), "\(minutes) min new")
        }
    }

    func testProfileAndInterestDomainsOnlyUsePublishedCatalogueDomains() throws {
        let interests = ["security", "ai", "dev", "systems", "cloud", "data", "mobile", "all", ""]
        for locale in ["fr", "en"] {
            let domains = try AcademyPracticeBank.domains(locale: locale)
            let ids = Set(domains.map(\.id))
            for profile in NativeLearnerProfile.allCases {
                XCTAssertTrue(Set(profile.practiceDomainIDs).isSubset(of: ids), profile.rawValue)
                for interest in interests {
                    let selected = AcademyPracticeBank.personalizedDomains(profile: profile, interest: interest, in: domains)
                    let selectedIDs = selected.map(\.id)
                    XCTAssertEqual(Set(selectedIDs).count, selectedIDs.count)
                    XCTAssertTrue(Set(selectedIDs).isSubset(of: ids))
                    XCTAssertTrue(Set(profile.practiceDomainIDs).isSubset(of: Set(selectedIDs)), "\(profile.rawValue) \(interest)")
                }
            }
            for interest in interests where interest != "all" && !interest.isEmpty {
                let selected = AcademyPracticeBank.personalizedDomains(profile: nil, interest: interest, in: domains)
                XCTAssertFalse(selected.isEmpty, interest)
                XCTAssertTrue(Set(selected.map(\.id)).isSubset(of: ids), interest)
            }
            XCTAssertTrue(AcademyPracticeBank.personalizedDomains(profile: nil, interest: "all", in: domains).isEmpty)
        }
    }

    func testExerciseEvidenceReferencesAreStableAndDistinct() throws {
        let exercises = AcademySafetyExercise.allCases
        let references = exercises.map(\.evidenceReference)
        XCTAssertEqual(Set(references).count, references.count)
        let pattern = #"^vekaid-exercise:[a-z0-9-]+-v1\z"#
        for (exercise, reference) in zip(exercises, references) {
            XCTAssertNotNil(reference.range(of: pattern, options: .regularExpression), reference)
            XCTAssertNotEqual(exercise.source(french: true), reference)
            XCTAssertTrue(exercise.evidenceReferences.contains(reference))
            XCTAssertTrue(exercise.evidenceReferences.contains(exercise.source(french: true)))
            XCTAssertTrue(exercise.evidenceReferences.contains(exercise.source(french: false)))
            let entry = try NativeEvidenceRegister.make(skill: .security, kind: .lab,
                                                        proof: "Preuve fictive", reference: reference)
            XCTAssertEqual(entry.ref, reference)
        }
        XCTAssertEqual(TicketLabField.evidenceReference, "vekaid-lab:ticket-redaction-v1")
        XCTAssertNotNil(TicketLabField.evidenceReference.range(of: #"^vekaid-lab:[a-z0-9-]+\z"#,
                                                                options: .regularExpression))
    }

    #if canImport(CryptoKit)
    func testDeclaredEvidenceReviewStatusesStayExplicitAndAccountScoped() throws {
        XCTAssertTrue(NativeAccounts.personalKeys.contains(NativeEvidenceReviews.key))
        let account = UUID()
        XCTAssertNotEqual(NativeAccounts.Space.account(account).key(NativeEvidenceReviews.key), NativeEvidenceReviews.key)

        for french in [true, false] {
            let selfLabel = NativeEvidenceReviews.label("self", french)
            XCTAssertTrue(selfLabel.contains(french ? "déclarée" : "declared"), selfLabel)
            XCTAssertTrue(selfLabel.contains(french ? "non validée" : "not validated"), selfLabel)
            let externalLabel = NativeEvidenceReviews.label("external", french)
            XCTAssertTrue(externalLabel.contains(french ? "déclaré" : "declared"), externalLabel)
            XCTAssertTrue(externalLabel.contains(french ? "non authentifié" : "not authenticated"), externalLabel)
            let reviseLabel = NativeEvidenceReviews.label("revise", french)
            XCTAssertTrue(reviseLabel.contains(french ? "déclaré" : "declared"), reviseLabel)
            let missingLabel = NativeEvidenceReviews.label(nil, french)
            XCTAssertTrue(missingLabel.contains(french ? "non revu" : "not reviewed"), missingLabel)
        }

        XCTAssertEqual(NativeEvidenceReviews.read(Data())?.isEmpty, true)
        XCTAssertNil(NativeEvidenceReviews.read(Data("not json".utf8)))
        var records: [String: NativeEvidenceReview] = [:]
        for index in 0...NativeEvidenceRegister.maxEntries {
            records["id-\(index)"] = NativeEvidenceReview(fingerprint: String(repeating: "a", count: 64),
                                                          status: "self", note: "Note",
                                                          date: Date(timeIntervalSince1970: 0))
        }
        XCTAssertNil(NativeEvidenceReviews.read(try JSONEncoder().encode(records)))
    }
    #endif
}
