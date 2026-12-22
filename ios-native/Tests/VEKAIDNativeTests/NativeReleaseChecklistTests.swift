import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeReleaseChecklistTests: XCTestCase {
    let source = #"{"format":"vekaid.backup.v23","version":"23.50.1","schemaVersion":2,"releases":[{"id":"search-console","title":"Google Search Console","status":"done","updatedAt":"2026-12-03T11:00:00.001Z"}],"tickets":[]}"#

    func testRealBackupShapeAndAllFourteenCheckIDs() throws {
        XCTAssertEqual(NativeReleaseCheck.allCases.map(\.rawValue), [
            "build", "security", "deploy", "title", "canonical", "robots", "sitemap",
            "headings", "accessibility", "performance", "links", "schema", "search-console", "proof"
        ])
        let result = try NativeReleaseChecklist.plan(Data(source.utf8), local: [])
        let item = try XCTUnwrap(result.added.first)
        XCTAssertEqual(item.id, .searchConsole)
        XCTAssertEqual(item.status, .done)
        XCTAssertEqual(try result.apply(to: []), [item])
    }

    func testImportNeverOverwritesLocalVerificationOrReplaysStalePreview() throws {
        let local = try NativeReleaseChecklist.set(.searchConsole, done: false, entries: [])
        let plan = try NativeReleaseChecklist.plan(Data(source.utf8), local: local)
        XCTAssertTrue(plan.added.isEmpty)
        XCTAssertEqual(plan.kept, 1)
        XCTAssertEqual(try plan.apply(to: local), local)
        XCTAssertThrowsError(try plan.apply(to: [])) {
            XCTAssertEqual($0 as? NativeReleaseChecklist.Rejection, .stale)
        }
    }

    func testAtomicStorePersistsCheckAndUncheckAfterReopen() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let path = dir.appendingPathComponent("release.json")
        let storage = NativeReleaseStore(path: path)
        XCTAssertEqual(try storage.load(), [])
        try storage.save(NativeReleaseChecklist.set(.security, done: true, entries: []))
        XCTAssertEqual(try NativeReleaseStore(path: path).load().first?.status, .done)
        try storage.save(NativeReleaseChecklist.set(.security, done: false, entries: storage.load()))
        let reopened = try NativeReleaseStore(path: path).load()
        XCTAssertEqual(reopened.first?.status, .todo)
        XCTAssertThrowsError(try storage.save(reopened + reopened))
        XCTAssertEqual(try storage.load(), reopened)
    }

    func testUnknownCheckInvalidDateDuplicateAndWrongSchemaAreRejected() throws {
        let chars = ["search-console", "2026-12-03T11:00:00.001Z", #""schemaVersion":2"#]
        let changes = ["unrecognised", "not-a-date", #""schemaVersion":3"#]
        for (original, changed) in zip(chars, changes) {
            let replaced = source.replacingOccurrences(of: original, with: changed)
            XCTAssertThrowsError(try NativeReleaseChecklist.plan(Data(replaced.utf8), local: []))
        }
        let item = try NativeReleaseChecklist.plan(Data(source.utf8), local: []).added[0]
        XCTAssertThrowsError(try NativeReleaseChecklist.validate([item, item])) {
            XCTAssertEqual($0 as? NativeReleaseChecklist.Rejection, .duplicate)
        }
        XCTAssertThrowsError(try NativeReleaseChecklist.plan(Data(repeating: 0, count: 5_000_001), local: []))
    }
}
