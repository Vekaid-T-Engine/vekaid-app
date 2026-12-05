import Foundation
import XCTest
@testable import VEKAIDNative

final class AcademyWebImportTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_798_142_400)

    func testReadsActualEnvelopeAndKeepsEveryExistingNativeValue() throws {
        let catalogue = try AcademyCatalog.index()
        let existing = AcademyReview.answer(correct: true, prior: nil, now: now)
        let current = AcademyProgress(reviews: [0: existing], certifications: ["ad": .doing])
        let preview = try AcademyWebImport.plan(envelope([row(0), row(48, correct: false)]),
                                                current: current, catalogue: catalogue, now: now)
        XCTAssertEqual(preview.additions, [48])
        XCTAssertEqual(preview.keptCount, 1)
        XCTAssertEqual(preview.proposed.reviews[0], existing)
        XCTAssertEqual(preview.proposed.certifications, current.certifications)
        let imported = try XCTUnwrap(preview.proposed.reviews[48])
        XCTAssertFalse(imported.correct)
        XCTAssertEqual(imported.streak, 0)
        XCTAssertEqual(imported.due, imported.reviewedAt, "Millisecond differences must not make a failed answer un-importable")
        XCTAssertFalse(try AcademyWebImport.plan(envelope([row(0), row(48, correct: false)]),
                                                 current: preview.proposed, catalogue: catalogue, now: now).hasChanges)
    }

    func testRejectsWrongReleaseUnknownIDsDuplicatesBrokenCadenceAndChangedMirror() throws {
        let catalogue = try AcademyCatalog.index()
        let current = AcademyProgress()
        let fixture: [(Data, AcademyWebImport.Rejection)] = [
            (try envelope([row(0)], version: "23.50.2"), .format),
            (try envelope([row(0)], schema: 3), .format),
            (try envelope([row(49)]), .malformed),
            (try envelope([row(0), row(0)]), .duplicate),
            (try envelope([row(0)], mirror: [row(48)]), .inconsistent),
            (try envelope([row(0, correct: false, extraOffset: 50)], mirror: [row(0, correct: false, extraOffset: -50)]), .inconsistent),
            (try envelope([row(0, extraOffset: 90_000)]), .malformed),
            (Data(repeating: 0, count: AcademyWebImport.maxBytes + 1), .size)
        ]
        for (bytes, expected) in fixture {
            XCTAssertThrowsError(try AcademyWebImport.plan(bytes, current: current, catalogue: catalogue, now: now)) {
                XCTAssertEqual($0 as? AcademyWebImport.Rejection, expected)
            }
        }
        XCTAssertFalse(try AcademyWebImport.plan(envelope([]), current: current, catalogue: catalogue, now: now).hasChanges)
    }

    func testRejectsStalePreviewWithoutWritingAndThenAllowsRepreview() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = root.appendingPathComponent("academy.json")
        defer { try? FileManager.default.removeItem(at: root) }
        let bytes = try envelope([row(48)])
        let catalogue = try AcademyCatalog.index()
        let current = AcademyProgress()
        let preview = try AcademyWebImport.plan(bytes, current: current, catalogue: catalogue, now: now)
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.path))
        let newer = AcademyProgress(certifications: ["ad": .done])
        try newer.write(at: store)
        XCTAssertThrowsError(try preview.commit(at: store)) { XCTAssertEqual($0 as? AcademyWebImport.Rejection, .changed) }
        XCTAssertEqual(try AcademyProgress.read(at: store), newer)
        let refreshed = try AcademyWebImport.plan(bytes, current: newer, catalogue: catalogue, now: now)
        XCTAssertEqual(try refreshed.commit(at: store).certifications, newer.certifications)
        XCTAssertEqual(try AcademyProgress.read(at: store).reviews[48]?.streak, 1)
    }

    func testBoundedFileReadDoesNotModifySource() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        let backup = root.appendingPathComponent("vekaid-backup.json")
        let symlink = root.appendingPathComponent("alias.json")
        let bytes = try envelope([row(48)])
        try bytes.write(to: backup)
        try FileManager.default.createSymbolicLink(at: symlink, withDestinationURL: backup)
        XCTAssertThrowsError(try AcademyWebImport.readSelectedFile(root))
        XCTAssertThrowsError(try AcademyWebImport.readSelectedFile(symlink))
        XCTAssertEqual(try AcademyWebImport.readSelectedFile(backup), bytes)
        XCTAssertEqual(try Data(contentsOf: backup), bytes)
    }

    private func row(_ id: Int, correct: Bool = true, extraOffset: Int64 = 0) -> [String: Any] {
        let at: Int64 = 1_796_284_800_703 // Date.now() approximation from the v23 writer shape
        return ["id": "academy:\(id)", "correct": correct, "streak": correct ? 1 : 0,
                "reviewedAt": "2026-12-03T08:00:00.703Z", "due": at + (correct ? 86_400_000 : -1) + extraOffset]
    }

    private func envelope(_ rows: [[String: Any]], mirror: [[String: Any]]? = nil,
                          version: String = "23.50.1", schema: Int = 2) throws -> Data {
        try JSONSerialization.data(withJSONObject: [
            "format": "vekaid.backup.v23", "version": version, "schemaVersion": schema, "at": "2026-12-03T09:00:00.010Z",
            "academy": rows, "meta": (mirror ?? rows) + [["id": "app", "schemaVersion": 2]],
            "tickets": [["id": "unrelated", "title": "not imported"]], "skills": [], "releases": [], "legacy": [:]
        ], options: [.sortedKeys])
    }
}
