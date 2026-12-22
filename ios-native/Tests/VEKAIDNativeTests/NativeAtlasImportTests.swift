import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeAtlasImportTests: XCTestCase {
    let date = "2026-12-03T11:00:00.001Z"

    func task(_ id: String = "t-1790670000000-1", title: String = "Relire le cahier", status: String = "done") -> [String: String] {
        ["id": id, "title": title, "status": status, "created": date]
    }

    func standalone(_ tasks: [[String: String]]) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["schema":"vekaid.atlas.tasks.v1","exported_at":date,"tasks":tasks])
    }

    func snapshot(_ version: Int, _ tasks: [[String: String]]) throws -> String {
        String(decoding: try JSONSerialization.data(withJSONObject: ["version":version,"tasks":tasks,
                                                                     "cooldowns":["claude":["state":"manual"]]]), as: UTF8.self)
    }

    func backup(atlas: String? = nil, deck: String? = nil, tickets: [[String: String]] = []) throws -> Data {
        let legacy: [String: Any] = ["atlas":atlas as Any? ?? NSNull(),"commanddeck":deck as Any? ?? NSNull(),
                                     "intel":"not part of mission migration"]
        return try JSONSerialization.data(withJSONObject: [
            "format":"vekaid.backup.v23","version":"23.50.1","schemaVersion":2,"tickets":tickets,"legacy":legacy
        ])
    }

    func testStandaloneImportReportsOriginAndPreservesLocalEdits() throws {
        let bytes = try standalone([task()])
        let original = Mission(title: "Relire le cahier")
        let plan = try NativeMissionWebImport.plan(bytes, current: [original])
        XCTAssertEqual(plan.legacyAddedCount, 1)
        XCTAssertEqual(try plan.apply(to: [original]).first, original)
        var imported = try XCTUnwrap(plan.additions.first)
        XCTAssertEqual(imported.webSourceID, "legacy-atlas:t-1790670000000-1")
        XCTAssertTrue(imported.completed)
        XCTAssertEqual(imported.webCreatedAt, date)
        imported.title = "Retouchée sur iPhone"
        imported.completed = false
        let repeatPlan = try NativeMissionWebImport.plan(bytes, current: [original, imported])
        XCTAssertEqual(repeatPlan.keptCount, 1)
        XCTAssertEqual(try repeatPlan.apply(to: [original, imported]), [original, imported])
    }

    func testBackupPrefersAtlasEvenWhenEmptyInsteadOfRevivingOldDeck() throws {
        let deck = try snapshot(4, [task("deck-001")])
        let atlas = try snapshot(5, [])
        let plan = try NativeMissionWebImport.plan(backup(atlas: atlas, deck: deck), current: [])
        XCTAssertTrue(plan.additions.isEmpty)
        let atlasWithTasks = try snapshot(5, [task("atlas-001")])
        let next = try NativeMissionWebImport.plan(backup(atlas: atlasWithTasks, deck: deck), current: [])
        XCTAssertEqual(next.additions.map(\.webSourceID), ["legacy-atlas:atlas-001"])
    }

    func testCommandDeckFallbackAndNamespaceAcrossReexports() throws {
        let row = task("same")
        let ticket = ["id":"same","title":"Ticket v23","status":"todo","createdAt":date,"updatedAt":date]
        let bytes = try backup(deck: snapshot(4, [row]), tickets: [ticket])
        let plan = try NativeMissionWebImport.plan(bytes, current: [])
        XCTAssertEqual(plan.legacyAddedCount, 1)
        XCTAssertEqual(plan.additions.map(\.webSourceID), ["same", "legacy-atlas:same"])
        let again = try NativeMissionWebImport.plan(standalone([row]), current: plan.additions)
        XCTAssertTrue(again.additions.isEmpty)
        XCTAssertEqual(again.keptCount, 1)
    }

    func testMalformedWrongVersionDuplicateAndOversizedDoNotAppend() throws {
        let bad = try backup(atlas: snapshot(4, [task()]))
        XCTAssertThrowsError(try NativeMissionWebImport.plan(bad, current: []))
        XCTAssertThrowsError(try NativeMissionWebImport.plan(standalone([task(), task()]), current: [])) {
            XCTAssertEqual($0 as? NativeMissionWebImport.Failure, .duplicate)
        }
        let unknownState = try standalone([task(status: "running")])
        XCTAssertThrowsError(try NativeMissionWebImport.plan(unknownState, current: []))
        let huge = Data((String(decoding: try standalone([task()]), as: UTF8.self)
                         + String(repeating: " ", count: 250_000)).utf8)
        XCTAssertThrowsError(try NativeMissionWebImport.plan(huge, current: [])) {
            XCTAssertEqual($0 as? NativeMissionWebImport.Failure, .size)
        }
    }
}
