import XCTest
@testable import VEKAIDNative

final class NativeTodaySummaryTests: XCTestCase {
    func testCountsStayLocalAndDistinguishEmptyFromUnavailable() {
        let mixed = [Mission(title: "active"), Mission(title: "completed", completed: true)]
        XCTAssertEqual(NativeTodaySummary.missions(mixed, loaded: true, failed: false), .init(active: .count(1), completed: .count(1)))
        XCTAssertEqual(NativeTodaySummary.missions([], loaded: true, failed: false), .init(active: .count(0), completed: .count(0)))
        XCTAssertEqual(NativeTodaySummary.missions([], loaded: false, failed: false), .init(active: .loading, completed: .loading))
        XCTAssertEqual(NativeTodaySummary.missions(mixed, loaded: true, failed: true), .init(active: .unavailable, completed: .unavailable))
    }

    func testBrandDashboardBreakdownUsesActualCountsAndNoInventedHistory() throws {
        let local = [Mission(title: "one"), Mission(title: "two"), Mission(title: "three", completed: true)]
        let chart = try XCTUnwrap(NativeTodaySummary.missions(local, loaded: true, failed: false).breakdown)
        XCTAssertEqual(chart.total, 3)
        XCTAssertEqual(chart.active, 2)
        XCTAssertEqual(chart.completed, 1)
        XCTAssertEqual(chart.activeFraction, 2.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(chart.completedFraction, 1.0 / 3.0, accuracy: 0.0001)

        let empty = try XCTUnwrap(NativeTodaySummary.missions([], loaded: true, failed: false).breakdown)
        XCTAssertEqual(empty.total, 0)
        XCTAssertEqual(empty.activeFraction, 0)
        XCTAssertEqual(empty.completedFraction, 0)

        let finished = try XCTUnwrap(NativeTodaySummary.missions([local[2]], loaded: true, failed: false).breakdown)
        XCTAssertEqual(finished.activeFraction, 0)
        XCTAssertEqual(finished.completedFraction, 1)

        XCTAssertNil(NativeTodaySummary.missions(local, loaded: false, failed: false).breakdown)
        XCTAssertNil(NativeTodaySummary.missions(local, loaded: true, failed: true).breakdown)
        XCTAssertNil(NativeTodaySummary.Missions(active: .count(-1), completed: .count(2)).breakdown)
        XCTAssertNil(NativeTodaySummary.Missions(active: .count(Int.max), completed: .count(1)).breakdown)
    }

    func testSummaryStringsExplicitlyCoverAllSupportedLanguages() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(NativeTodaySummary.supportedLocales, locales)
        for locale in locales {
            XCTAssertTrue(NativeTodaySummary.Copy.allCases.allSatisfy { !NativeTodaySummary.text($0, locale).isEmpty })
        }
    }
}
