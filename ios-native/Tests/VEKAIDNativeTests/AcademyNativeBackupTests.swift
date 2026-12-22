import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyNativeBackupTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_798_142_400)

    func testNativeRoundTripAndReplayPreserveReviewScheduleAndCertificationStatus() throws {
        let catalogue = try AcademyCatalog.index()
        let review = AcademyReview.answer(correct: true, prior: nil, now: now)
        let original = AcademyProgress(reviews: [48: review], certifications: ["dp700": .doing, "ad": .done])
        let data = try AcademyNativeBackup.encode(original, catalogue: catalogue)
        let plan = try AcademyNativeBackup.plan(data, current: AcademyProgress(), catalogue: catalogue)
        XCTAssertTrue(plan.isNative)
        XCTAssertEqual(plan.reviewAdditions, 1)
        XCTAssertEqual(plan.certificationAdditions, 2)
        try withStore { url in
            XCTAssertEqual(try plan.commit(at: url), original)
            XCTAssertEqual(try AcademyProgress.read(at: url), original)
            let replay = try AcademyNativeBackup.plan(data, current: original, catalogue: catalogue)
            XCTAssertFalse(replay.hasChanges)
            XCTAssertEqual(replay.keptReviews, 1)
            XCTAssertEqual(replay.keptCertifications, 2)
            XCTAssertEqual(try replay.commit(at: url), original)
        }
    }

    func testExistingLocalValuesAndNewerDiskStateAreNeverOverwritten() throws {
        let catalogue = try AcademyCatalog.index()
        let before = AcademyReview.answer(correct: false, prior: nil, now: now)
        let conflict = AcademyReview.answer(correct: true, prior: nil, now: now)
        let current = AcademyProgress(reviews: [0: before], certifications: ["dp700": .todo])
        let archive = AcademyProgress(reviews: [0: conflict, 48: conflict], certifications: ["dp700": .done, "ad": .doing])
        let data = try AcademyNativeBackup.encode(archive, catalogue: catalogue)
        let plan = try AcademyNativeBackup.plan(data, current: current, catalogue: catalogue)
        XCTAssertEqual(plan.proposed.reviews, [0: before, 48: conflict])
        XCTAssertEqual(plan.proposed.certifications, ["dp700": .todo, "ad": .doing])
        XCTAssertEqual(plan.keptReviews, 1)
        XCTAssertEqual(plan.keptCertifications, 1)
        try withStore { url in
            let newer = AcademyProgress(reviews: [0: conflict], certifications: ["dp700": .doing])
            try newer.write(at: url)
            XCTAssertThrowsError(try plan.commit(at: url)) { XCTAssertEqual($0 as? AcademyWebImport.Rejection, .changed) }
            XCTAssertEqual(try AcademyProgress.read(at: url), newer)
        }
    }

    func testInvalidArchivesFailClosed() throws {
        let catalogue = try AcademyCatalog.index()
        let data = try AcademyNativeBackup.encode(.init(certifications: ["ad": .done]), catalogue: catalogue)
        let baseline = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        for (key, value, reason): (String, Any, AcademyWebImport.Rejection) in [
            ("version", 2, .format), ("curriculum", "unknown", .curriculum),
            ("certifications", [["id":"ad","status":"done"], ["id":"ad","status":"todo"]], .duplicate),
            ("certifications", [["id":"ad","status":"unrecognized"]], .format)
        ] {
            var damaged = baseline
            damaged[key] = value
            let bytes = try JSONSerialization.data(withJSONObject: damaged)
            XCTAssertThrowsError(try AcademyNativeBackup.plan(bytes, current: .init(), catalogue: catalogue)) {
                XCTAssertEqual($0 as? AcademyWebImport.Rejection, reason)
            }
        }
        let oversized = data + Data(repeating: 32, count: AcademyNativeBackup.maxBytes)
        XCTAssertThrowsError(try AcademyNativeBackup.plan(oversized, current: .init(), catalogue: catalogue)) {
            XCTAssertEqual($0 as? AcademyWebImport.Rejection, .size)
        }
    }

    func testWebBackupStillUsesTheExistingPlannerAndKeepsCertifications() throws {
        let catalogue = try AcademyCatalog.index()
        let current = AcademyProgress(certifications: ["dp700": .doing])
        let bytes = Data(#"{"format":"vekaid.backup.v23","version":"23.50.1","schemaVersion":2,"at":"2026-12-03T09:00:00.010Z","academy":[],"meta":[]}"#.utf8)
        let plan = try AcademyNativeBackup.plan(bytes, current: current, catalogue: catalogue)
        XCTAssertFalse(plan.isNative)
        XCTAssertFalse(plan.hasChanges)
        XCTAssertEqual(plan.proposed, current)
    }

    func testBackupCopyCoversEverySupportedLanguage() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(AcademyNativeBackupCopy.complete(locale), locale)
        }
    }

    private func withStore(_ body: (URL) throws -> Void) throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try body(dir.appendingPathComponent("academy.json"))
    }
}
