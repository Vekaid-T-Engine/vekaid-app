import XCTest
@testable import VEKAIDNative

final class NativeClientStudioTests: XCTestCase {
    func testOlderMissionsDecodeWithoutAStudioKind() throws {
        let old = Data(#"[{"id":"7F1C8F2E-1D7E-4E43-9B6A-0C0B9C5A1A11","title":"Ancienne","completed":false}]"#.utf8)
        let missions = try JSONDecoder().decode([Mission].self, from: old)
        XCTAssertNil(missions[0].studio)
        XCTAssertTrue(NativeStudioKind.allCases.allSatisfy { $0.missions(in: missions).isEmpty })
    }

    func testEachKindListsOnlyItsOwnMissionsAndTheTagSurvivesEditingAndStorage() throws {
        let image = Mission(title: "Affiche", studio: NativeStudioKind.image.rawValue)
        let voice = Mission(title: "Narration", studio: NativeStudioKind.voice.rawValue)
        let plain = Mission(title: "Sans studio")
        let all = try XCTUnwrap(NativeMissionChanges.appendNew(image, to: [plain, voice]))
        XCTAssertEqual(NativeStudioKind.image.missions(in: all).map(\.title), ["Affiche"])
        XCTAssertEqual(NativeStudioKind.voice.missions(in: all).map(\.title), ["Narration"])
        XCTAssertTrue(NativeStudioKind.video.missions(in: all).isEmpty)

        let edited = try XCTUnwrap(NativeMissionChanges.edit(image, title: "Affiche v2", outcome: "", evidence: "", completed: true))
        XCTAssertEqual(edited.studio, "image")
        let restored = try JSONDecoder().decode([Mission].self, from: JSONEncoder().encode(all + [edited]))
        XCTAssertEqual(restored.filter { $0.studio == "image" }.count, 2)
        XCTAssertNil(restored.first { $0.title == "Sans studio" }?.studio)
    }

    func testEveryKindHasANameAndADetailInEveryShellLocale() {
        for id in ["fr", "en", "de", "ar", "ja", "zh-Hans"] {
            let language = NativeShellLocale.resolve(id, systemIdentifier: "en")
            for kind in NativeStudioKind.allCases {
                XCTAssertFalse(kind.name(language).isEmpty, "\(id) \(kind)")
                XCTAssertFalse(kind.detail(language).isEmpty, "\(id) \(kind)")
            }
        }
    }
}
