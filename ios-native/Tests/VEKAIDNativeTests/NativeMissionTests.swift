import XCTest
@testable import VEKAIDNative

final class NativeMissionTests: XCTestCase {
    func testWorkPreviewShowsRealOutcomeThenContextWithoutPersistingDerivedData() throws {
        let mission = Mission(title: "Recette", outcome: "  Approuver le menu\n",
                              context: "Information secondaire")
        XCTAssertEqual(mission.workPreview, "Approuver le menu")
        let data = try JSONEncoder().encode(mission)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("workPreview"))
        XCTAssertEqual(try JSONDecoder().decode(Mission.self, from: data), mission)
        XCTAssertEqual(Mission(title: "A", outcome: " ", context: "  ملاحظة  ").workPreview, "ملاحظة")
        XCTAssertNil(Mission(title: "A", evidence: "Ce lien n’est pas un résultat").workPreview)
    }

    func testOriginalMissionFixtureIsReadableWithoutReset() throws {
        let fixture = Data(#"[{"id":"D0F603BE-78E7-4DB6-9A3D-07AADCA1E695","title":"Migration","completed":true}]"#.utf8)
        let old = try XCTUnwrap(try JSONDecoder().decode([Mission].self, from: fixture).first)
        XCTAssertTrue(old.completed)
        XCTAssertNil(old.evidence)
        let edited = try XCTUnwrap(NativeMissionChanges.edit(old, title: old.title,
            outcome: "Recette vérifiée", evidence: "Série 42", completed: true))
        XCTAssertEqual(old.id, edited.id)
        XCTAssertEqual(NativeMissionFilter.done.apply([old, edited], query: "recette"), [edited])
        XCTAssertTrue(NativeMissionFilter.active.apply([edited], query: "").isEmpty)
    }

    func testInvalidEditCannotCreateReplacement() {
        let old = Mission(title: "Mission initiale")
        XCTAssertNil(NativeMissionChanges.edit(old, title: " ", outcome: "", evidence: "", completed: true))
        XCTAssertNil(NativeMissionChanges.edit(old, title: String(repeating: "a", count: 201),
                                               outcome: "", evidence: "", completed: true))
        XCTAssertNil(NativeMissionChanges.edit(old, title: old.title, outcome: "",
                        evidence: String(repeating: "a", count: 4001), completed: true))
    }

    func testHomeContinuationHasHonestLoadingFailureAndEmptyStates() {
        let open = Mission(title: "Planifier")
        XCTAssertEqual(NativeMissionNext.resolve([open], loaded: false, failed: false), .loading)
        XCTAssertEqual(NativeMissionNext.resolve([open], loaded: false, failed: true), .unavailable)
        XCTAssertEqual(NativeMissionNext.resolve([], loaded: true, failed: false), .empty)
        XCTAssertEqual(NativeMissionNext.resolve([Mission(title: "Fait", completed: true)], loaded: true, failed: false), .empty)
    }

    func testHomeContinuationUsesFirstIncompleteLocalMissionNotLastOrCompleted() {
        let first = Mission(title: "Revoir le plan")
        let done = Mission(title: "Fait", completed: true)
        let last = Mission(title: "Vérifier")
        XCTAssertEqual(NativeMissionNext.resolve([done, first, last], loaded: true, failed: false), .resume(first))
    }
    func testAppendingStructuredDraftPreservesExistingTicketsAndEveryNewField() throws {
        let old = Mission(title: "Existante", completed: true, outcome: "Acquis")
        let proposed = Mission(title: "  Nouvelle  ", outcome: " Livraison ", evidence: "Série 42",
                               context: "Contexte", constraints: "Budget", acceptance: "Critères",
                               tests: "Recette")
        let saved = try XCTUnwrap(NativeMissionChanges.appendNew(proposed, to: [old]))
        XCTAssertEqual(saved.first, old)
        let bytes = try JSONEncoder().encode(saved)
        XCTAssertEqual(try JSONDecoder().decode([Mission].self, from: bytes), saved)
        let created = try XCTUnwrap(saved.last)
        XCTAssertEqual(created.id, proposed.id)
        XCTAssertEqual(created.title, "Nouvelle")
        XCTAssertEqual(created.workPreview, "Livraison")
        XCTAssertEqual(created.evidence, proposed.evidence)
        XCTAssertEqual(created.context, proposed.context)
        XCTAssertEqual(created.constraints, proposed.constraints)
        XCTAssertEqual(created.acceptance, proposed.acceptance)
        XCTAssertEqual(created.tests, proposed.tests)
        XCTAssertFalse(created.completed)
        XCTAssertNil(NativeMissionChanges.appendNew(proposed, to: saved))
        XCTAssertNil(NativeMissionChanges.appendNew(Mission(title: " "), to: saved))
        XCTAssertNil(NativeMissionChanges.appendNew(Mission(title: "A", tests: String(repeating: "a", count: 4001)), to: saved))
        let limit = Array(repeating: old, count: NativeMissionChanges.maxCount)
        XCTAssertNil(NativeMissionChanges.appendNew(proposed, to: limit))
    }

}
