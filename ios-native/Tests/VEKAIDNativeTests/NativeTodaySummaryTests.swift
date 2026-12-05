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

    func testSummaryStringsExplicitlyCoverAllSupportedLanguages() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(NativeTodaySummary.supportedLocales, locales)
        for locale in locales {
            XCTAssertTrue(NativeTodaySummary.Copy.allCases.allSatisfy { !NativeTodaySummary.text($0, locale).isEmpty })
        }
    }
}
