import XCTest
@testable import VEKAIDNative

final class NativeHomeCoverageTests: XCTestCase {
    func testCountsOnlyObservedFamiliesAndDistinguishesFailedRead() {
        let model = NativeHomeCoverage(windows: .present, availability: .unreadable, github: .missing)
        XCTAssertEqual(model.observed, 1)
        XCTAssertTrue(model.incomplete)
        let all = NativeHomeCoverage(windows: .present, availability: .present, github: .present)
        XCTAssertEqual(all.observed, 3)
        XCTAssertFalse(all.incomplete)
    }

    func testAbsenceAndUnverifiedReportsDoNotIncreaseCoverage() {
        enum Failure: Error { case unreadable }
        XCTAssertEqual(NativeHomeCoverage.local { Optional<Int>.none }, .missing)
        XCTAssertEqual(NativeHomeCoverage.local({ [false] }, reportsObservation: { $0.contains(true) }), .missing)
        XCTAssertEqual(NativeHomeCoverage.local({ [false, true] }, reportsObservation: { $0.contains(true) }), .present)
        XCTAssertEqual(NativeHomeCoverage.local { () -> Int? in throw Failure.unreadable }, .unreadable)
    }

    func testEveryLocaleHasAnEvidenceDisclosureAndRealActionLabel() {
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeHomeCoverage.hasCopy(code), code)
        }
        XCTAssertTrue(NativeHomeCoverage.text(.scope, "fr").contains("aucune activité en direct"))
    }
}
