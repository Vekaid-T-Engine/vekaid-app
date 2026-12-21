import XCTest
@testable import VEKAIDNative

final class AcademyRoadmapTests: XCTestCase {
    func testInventory() {
        let courses = AcademyRoadmap.courses
        let practice = AcademyRoadmap.practice
        XCTAssertEqual(AcademyRoadmap.weeks.map(\.id), Array(1...12))
        XCTAssertEqual(courses.count, 69)
        XCTAssertEqual(practice.count, 78)
        XCTAssertEqual(Set((courses + practice).map(\.id)).count, 147)
        XCTAssertEqual(Set(courses.compactMap(\.url)).count, 69)
        XCTAssertTrue(courses.allSatisfy { $0.url?.scheme == "https" && $0.url?.host != nil })
        XCTAssertTrue(practice.allSatisfy { $0.url == nil })
    }

    func testExistingCompletionAndRoundTrip() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("progress.json")
        var state = AcademyProgress(certifications: ["ad": .done, "az900": .doing])
        XCTAssertEqual(AcademyRoadmap.count(AcademyRoadmap.courses, in: state), 1)
        state.certifications["plan.prep-az900"] = .done
        state.certifications["practice.1.1"] = .done
        try state.write(at: url)
        var restored = try AcademyProgress.read(at: url)
        XCTAssertEqual(restored, state)
        XCTAssertEqual(AcademyRoadmap.count(AcademyRoadmap.courses, in: restored), 2)
        XCTAssertEqual(AcademyRoadmap.count(AcademyRoadmap.practice, in: restored), 1)
        restored.certifications["ad"] = .todo
        XCTAssertEqual(AcademyRoadmap.count(AcademyRoadmap.courses, in: restored), 1)
        XCTAssertEqual(restored.certifications["az900"], .doing)
    }
}
