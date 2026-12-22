import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeMissionWebImportTests: XCTestCase {
    private let time = "2026-12-03T11:00:00.001Z"

    private func ticket(_ id: String = "67d20163-97d9-4bb0-9c0b-d5b4370516d4") -> [String: String] {
        ["id": id, "title": "Relire la recette", "context": "Déploiement", "outcome": "Recette prête",
         "constraints": "Zéro dépense", "acceptance": "Tout vérifié", "tests": "Redémarrage et réseau",
         "proof": "https://example.com/check", "status": "done", "createdAt": time, "updatedAt": time]
    }

    private func export(_ tickets: [[String: String]], version: Int = 2) throws -> Data {
        try JSONSerialization.data(withJSONObject: [
            "format": "vekaid.backup.v23", "version": "23.50.1", "schemaVersion": version,
            "at": time, "tickets": tickets, "skills": [["opaque": "not imported"]],
            "meta": [], "releases": [], "academy": [], "legacy": ["atlas": NSNull()]
        ])
    }

    func testImportKeepsStructuredFieldsAndSeparateLocalMissionWithSameTitle() throws {
        let local = Mission(title: "Relire la recette")
        let bytes = try export([ticket(), ticket("1790670000000-0.123456789")])
        let preview = try NativeMissionWebImport.plan(bytes, current: [local])
        XCTAssertEqual(preview.additions.count, 2)
        let result = try preview.apply(to: [local])
        XCTAssertEqual(result.first, local)
        let imported = result[1]
        XCTAssertTrue(imported.completed)
        XCTAssertEqual(imported.context, "Déploiement")
        XCTAssertEqual(imported.outcome, "Recette prête")
        XCTAssertEqual(imported.constraints, "Zéro dépense")
        XCTAssertEqual(imported.acceptance, "Tout vérifié")
        XCTAssertEqual(imported.tests, "Redémarrage et réseau")
        XCTAssertEqual(imported.evidence, "https://example.com/check")
        XCTAssertEqual(imported.webCreatedAt, time)
        XCTAssertEqual(imported.webUpdatedAt, time)
        XCTAssertEqual(NativeMissionFilter.done.apply(result, query: "deploiement").count, 2)
        XCTAssertEqual(try JSONDecoder().decode([Mission].self, from: JSONEncoder().encode(result)), result)
    }

    func testRepeatedImportKeepsLocalChangesAndImportedID() throws {
        let bytes = try export([ticket()])
        let original = try XCTUnwrap(try NativeMissionWebImport.plan(bytes, current: []).additions.first)
        let edited = try XCTUnwrap(NativeMissionChanges.edit(original, title: "Modifiée sur l’iPhone",
                                                             outcome: "Nouveau résultat", evidence: "Sur place",
                                                             completed: false, tests: "Hors connexion"))
        XCTAssertEqual(edited.webSourceID, original.webSourceID)
        XCTAssertEqual(edited.context, original.context)
        let repeatPlan = try NativeMissionWebImport.plan(bytes, current: [edited])
        XCTAssertTrue(repeatPlan.additions.isEmpty)
        XCTAssertEqual(repeatPlan.keptCount, 1)
        XCTAssertEqual(try repeatPlan.apply(to: [edited]), [edited])
    }

    func testRejectsStalePreviewAndDoesNotMutateBaseline() throws {
        let local = Mission(title: "Avant")
        let plan = try NativeMissionWebImport.plan(export([ticket()]), current: [local])
        var changed = local
        changed.title = "Après"
        XCTAssertThrowsError(try plan.apply(to: [changed])) {
            XCTAssertEqual($0 as? NativeMissionWebImport.Failure, .changed)
        }
    }

    func testRejectsMalformedDuplicateUnsupportedAndOversizedExports() throws {
        var malformed = ticket()
        malformed["status"] = "unknown"
        XCTAssertThrowsError(try NativeMissionWebImport.plan(export([malformed]), current: []))
        malformed = ticket()
        malformed["context"] = String(repeating: "a", count: 4001)
        XCTAssertThrowsError(try NativeMissionWebImport.plan(export([malformed]), current: []))
        XCTAssertThrowsError(try NativeMissionWebImport.plan(export([ticket(), ticket()]), current: [])) {
            XCTAssertEqual($0 as? NativeMissionWebImport.Failure, .duplicate)
        }
        XCTAssertThrowsError(try NativeMissionWebImport.plan(export([ticket()], version: 3), current: [])) {
            XCTAssertEqual($0 as? NativeMissionWebImport.Failure, .format)
        }
        XCTAssertThrowsError(try NativeMissionWebImport.plan(Data(repeating: 32, count: 5_000_001), current: [])) {
            XCTAssertEqual($0 as? NativeMissionWebImport.Failure, .size)
        }
        let full = (0..<NativeMissionChanges.maxCount).map { Mission(title: "Mission \($0)") }
        XCTAssertThrowsError(try NativeMissionWebImport.plan(export([ticket()]), current: full)) {
            XCTAssertEqual($0 as? NativeMissionWebImport.Failure, .capacity)
        }
    }

    func testBackwardsCompatibleWithExistingNativeMission() throws {
        let legacy = Data(#"[{"id":"67d20163-97d9-4bb0-9c0b-d5b4370516d4","completed":false,"title":"Native existante"}]"#.utf8)
        let existing = try JSONDecoder().decode([Mission].self, from: legacy)
        XCTAssertEqual(existing.first?.title, "Native existante")
        XCTAssertNil(existing.first?.webSourceID)
        let empty = try NativeMissionWebImport.plan(export([]), current: existing)
        XCTAssertEqual(try empty.apply(to: existing), existing)
    }
}
