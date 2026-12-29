import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeThreadMissionTests: XCTestCase {
    func testLinkSurvivesReloadAndDoesNotChangeLessonOrProgress() throws {
        let old = NativeLearningThread(id: String(repeating: "a", count: 64), title: "Sample",
            source: "Example", url: try XCTUnwrap(URL(string: "https://example.org/")),
            summary: "Sample", date: "2026-12-30", stage: .apply, lessonID: 7)
        var thread = try JSONDecoder().decode(NativeLearningThread.self, from: JSONEncoder().encode(old))
        XCTAssertNil(thread.missionID)
        let mission = UUID()
        try thread.setLinkedMission(mission, expected: old)
        let snapshot = try JSONDecoder().decode(NativeLearningThread.self, from: JSONEncoder().encode(thread))
        XCTAssertEqual(snapshot.missionID, mission)
        XCTAssertThrowsError(try thread.setLinkedMission(nil, expected: old))
        try thread.setLinkedMission(nil, expected: snapshot)
        XCTAssertNil(thread.missionID)
        XCTAssertEqual(thread.stage, .apply)
        XCTAssertEqual(thread.lessonID, 7)
    }
}
