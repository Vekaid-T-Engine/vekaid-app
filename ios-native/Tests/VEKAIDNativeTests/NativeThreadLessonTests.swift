import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeThreadLessonTests: XCTestCase {
    func testLegacyThreadLinkRoundTripAndStaleEdit() throws {
        let original = NativeLearningThread(id: String(repeating: "a", count: 64), title: "Network",
            source: "Example", url: try XCTUnwrap(URL(string: "https://example.org/")),
            summary: "Example", date: "2026-12-29", stage: .learn, skipped: [.note])
        let legacy = try JSONEncoder().encode(original)
        XCTAssertFalse(String(decoding: legacy, as: UTF8.self).contains("lessonID"))
        var current = try JSONDecoder().decode(NativeLearningThread.self, from: legacy)
        XCTAssertNil(current.lessonID)
        try current.setLinkedLesson(42, expected: original)
        let restored = try JSONDecoder().decode(NativeLearningThread.self, from: JSONEncoder().encode(current))
        XCTAssertEqual(restored.lessonID, 42)
        XCTAssertEqual(restored.stage, .learn)
        XCTAssertEqual(restored.skipped, [.note])
        XCTAssertThrowsError(try current.setLinkedLesson(7, expected: original))
        XCTAssertEqual(current.lessonID, 42)
        try current.setLinkedLesson(nil, expected: restored)
        XCTAssertNil(current.lessonID)
        XCTAssertEqual(current.stage, .learn)
    }
}
