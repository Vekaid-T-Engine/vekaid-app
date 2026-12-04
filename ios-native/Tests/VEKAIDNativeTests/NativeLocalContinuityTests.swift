import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeLocalContinuityTests: XCTestCase {
    func testMissingAcademyIsEmptyButInvalidOrOversizedIsUnavailableWithoutWriting() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = directory.appendingPathComponent("academy.json")
        let manager = FileManager.default
        try manager.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? manager.removeItem(at: directory) }
        let count = { NativeLocalContinuity.count { try AcademyProgress.read(at: file).reviews.count } }
        XCTAssertEqual(count(), .count(0))
        XCTAssertFalse(manager.fileExists(atPath: file.path))

        for content in [Data(), Data("not json".utf8), Data(repeating: 65, count: 256 * 1024 + 1)] {
            try content.write(to: file)
            XCTAssertEqual(count(), .unavailable)
            XCTAssertEqual(try Data(contentsOf: file), content)
        }
        let review = AcademyReview.answer(correct: true, prior: nil, now: Date())
        try AcademyProgress(reviews: [1: review]).write(at: file)
        XCTAssertEqual(count(), .count(1))
    }

    func testDeviceNetworkStatesAndScopeAreLocalizedWithoutImplyingSync() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeLocalContinuity.hasCopy(locale), locale)
            let localized = [NativeLocalContinuity.Copy.checking, .connected, .offline].map {
                NativeLocalContinuity.text($0, locale)
            }
            XCTAssertEqual(Set(localized).count, 3, locale)
        }
        XCTAssertTrue(NativeLocalContinuity.text(.scope, "zh-Hans").contains("并不代表"))
    }
}
