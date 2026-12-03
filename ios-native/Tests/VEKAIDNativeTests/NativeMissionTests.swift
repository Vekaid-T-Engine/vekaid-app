import XCTest
@testable import VEKAIDNative

final class NativeMissionTests: XCTestCase {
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
}
