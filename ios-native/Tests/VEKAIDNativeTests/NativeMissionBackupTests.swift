import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeMissionBackupTests: XCTestCase {
    func testNativeExportIsLosslessAndDoesNotIncludeOtherStores() throws {
        let local = Mission(title: "Mission", completed: true, outcome: "Résultat", evidence: "Note",
                            context: "Contexte", constraints: "Budget", acceptance: "Acceptation", tests: "Tests")
        let imported = Mission(title: "Origine", webSourceID: "legacy-atlas:fixture_1", webCreatedAt: "2026-12-03T19:00:00.000Z")
        let data = try NativeMissionBackup.encode([local, imported])
        let object = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["schema", "missions"])
        let preview = try NativeMissionBackup.readPlan(data, current: [])
        XCTAssertEqual(try preview.apply(to: []), [local, imported])
    }

    func testRestorePreviewsAndNeverOverridesLocalEditsOrCrossFormatSource() throws {
        let incoming = Mission(title: "Ancien", webSourceID: "web-1")
        var edited = incoming
        edited.title = "Modifié localement"
        let differentIdentitySameSource = Mission(title: "Import précédent", webSourceID: "web-1")
        let other = Mission(title: "Nouveau")
        let bytes = try NativeMissionBackup.encode([incoming, other])
        for local in [edited, differentIdentitySameSource] {
            let plan = try NativeMissionBackup.plan(bytes, current: [local])
            XCTAssertEqual(plan.keptCount, 1)
            XCTAssertEqual(try plan.apply(to: [local]), [local, other])
            XCTAssertThrowsError(try plan.apply(to: [local, other]))
        }
    }

    func testRejectsDuplicateVettedIdentityInvalidSourceAndOversizedInput() throws {
        let mission = Mission(title: "M")
        XCTAssertThrowsError(try NativeMissionBackup.encode([mission, mission]))
        XCTAssertThrowsError(try NativeMissionBackup.encode([Mission(title: "M", webSourceID: "http://example.test")]))
        XCTAssertThrowsError(try NativeMissionBackup.encode([Mission(title: "M", context: String(repeating: "a", count: 4001))]))
        XCTAssertThrowsError(try NativeMissionBackup.plan(Data(repeating: 0, count: AcademyWebImport.maxBytes + 1), current: []))
    }

    func testAtlasStillUsesItsVerifiedImportPlan() throws {
        let data = Data(#"{"schema":"vekaid.atlas.tasks.v1","tasks":[{"id":"test","title":"Ancienne","status":"todo"}]}"#.utf8)
        let plan = try NativeMissionBackup.readPlan(data, current: [])
        XCTAssertEqual(plan.legacyAddedCount, 1)
        XCTAssertEqual(plan.additions.first?.webSourceID, "legacy-atlas:test")
    }

    func testSyntheticMissionBackupImportIsDuplicateFreeAndReplaySafe() throws {
        let local = (0..<30).map { Mission(title: "Local \($0)", webSourceID: "web-\($0)") }
        let incoming = (0..<30).map { Mission(title: "Renamed \($0)", webSourceID: "web-\($0)") }
            + (30..<60).map { Mission(title: "New \($0)", webSourceID: "web-\($0)") }
        let data = try NativeMissionBackup.encode(incoming)
        let plan = try NativeMissionBackup.plan(data, current: local)
        XCTAssertEqual(plan.additions.count, 30)
        XCTAssertEqual(plan.keptCount, 30)
        let merged = try plan.apply(to: local)
        XCTAssertEqual(merged.count, 60)
        XCTAssertEqual(Set(merged.map(\.id)).count, 60)
        XCTAssertEqual(Set(merged.compactMap(\.webSourceID)).count, 60)
        let replay = try NativeMissionBackup.plan(data, current: merged)
        XCTAssertTrue(replay.additions.isEmpty)
        XCTAssertEqual(replay.keptCount, 60)
        XCTAssertEqual(try replay.apply(to: merged), merged)
    }
}
