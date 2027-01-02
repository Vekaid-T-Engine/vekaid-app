import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyMasteryTests: XCTestCase {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func domain(_ id: String, ids: ClosedRange<Int>) -> AcademyPracticeDomain {
        AcademyPracticeDomain(
            id: id,
            labelKey: id,
            questions: ids.map {
                AcademyLesson(id: $0, topic: id, title: "Q\($0)", explanation: "E",
                              question: "Q?", correct: "Yes", incorrect: "No",
                              practice: "Try", reference: nil,
                              source: "native-practice", searchTerms: [id])
            }
        )
    }

    private func review(correct: Bool, streak: Int = 1, dueOffset: TimeInterval = -60) -> AcademyReview {
        AcademyReview(streak: correct ? streak : 0,
                      due: now.addingTimeInterval(dueOffset),
                      reviewedAt: now.addingTimeInterval(-86_400),
                      correct: correct)
    }

    func testLevelsArePrudentAndEvidenceBased() {
        XCTAssertEqual(AcademyMastery.Snapshot(
            domainID: "a", total: 10, studied: 0, correct: 0,
            dueMistakes: 0, dueReviews: 0, strongestStreak: 0).level, .discovery)
        XCTAssertEqual(AcademyMastery.Snapshot(
            domainID: "a", total: 10, studied: 4, correct: 1,
            dueMistakes: 2, dueReviews: 2, strongestStreak: 0).level, .fragile)
        XCTAssertEqual(AcademyMastery.Snapshot(
            domainID: "a", total: 10, studied: 6, correct: 5,
            dueMistakes: 0, dueReviews: 1, strongestStreak: 3).level, .consolidating)
        XCTAssertEqual(AcademyMastery.Snapshot(
            domainID: "a", total: 10, studied: 9, correct: 8,
            dueMistakes: 0, dueReviews: 1, strongestStreak: 4).level, .mastered)
        // A due mistake blocks the mastered label even with strong coverage.
        XCTAssertNotEqual(AcademyMastery.Snapshot(
            domainID: "a", total: 10, studied: 10, correct: 9,
            dueMistakes: 1, dueReviews: 1, strongestStreak: 4).level, .mastered)
    }

    func testDueMistakesBeatProfilePreference() {
        let domains = [domain("support", ids: 1000...1009),
                       domain("security", ids: 2000...2009),
                       domain("cloud", ids: 3000...3009)]
        var reviews: [Int: AcademyReview] = [1000: review(correct: true)]
        for id in 2000...2004 { reviews[id] = review(correct: id > 2002) }
        for id in 3000...3007 { reviews[id] = review(correct: id > 3000, dueOffset: 86_400) }
        let progress = AcademyProgress(reviews: reviews)

        let recommendation = AcademyMastery.recommendation(
            domains: domains, progress: progress,
            preferredDomainIDs: ["support", "cloud"], now: now)

        XCTAssertEqual(recommendation?.snapshot.domainID, "security")
        XCTAssertEqual(recommendation?.reason, .dueMistakes)
        XCTAssertEqual(recommendation?.snapshot.dueMistakes, 3)
    }

    func testProfileFocusThenCoverageGapAndMaintenance() {
        let domains = [domain("support", ids: 1000...1009),
                       domain("cloud", ids: 3000...3009)]
        var reviews: [Int: AcademyReview] = [1000: review(correct: true, dueOffset: 86_400)]
        for id in 3000...3007 { reviews[id] = review(correct: true, dueOffset: 86_400) }

        let focused = AcademyMastery.recommendation(
            domains: domains, progress: AcademyProgress(reviews: reviews),
            preferredDomainIDs: ["support", "cloud"], now: now)
        XCTAssertEqual(focused?.snapshot.domainID, "support")
        XCTAssertEqual(focused?.reason, .profileFocus)

        let gap = AcademyMastery.recommendation(
            domains: domains, progress: AcademyProgress(reviews: reviews), now: now)
        XCTAssertEqual(gap?.snapshot.domainID, "support")
        XCTAssertEqual(gap?.reason, .coverageGap)

        var complete: [Int: AcademyReview] = [:]
        for id in 1000...1009 { complete[id] = review(correct: true, streak: 4, dueOffset: 86_400) }
        for id in 3000...3009 { complete[id] = review(correct: true, streak: 4, dueOffset: 172_800) }
        let maintenance = AcademyMastery.recommendation(
            domains: domains, progress: AcademyProgress(reviews: complete), now: now)
        XCTAssertEqual(maintenance?.reason, .maintenance)
    }

    func testEmptyCatalogueAndDeterministicTies() {
        XCTAssertNil(AcademyMastery.recommendation(
            domains: [], progress: AcademyProgress(), now: now))
        let domains = [domain("zeta", ids: 1000...1009), domain("alpha", ids: 2000...2009)]
        let recommendation = AcademyMastery.recommendation(
            domains: domains, progress: AcademyProgress(), now: now)
        XCTAssertEqual(recommendation?.snapshot.domainID, "alpha")
        XCTAssertEqual(recommendation?.reason, .coverageGap)
    }
}
