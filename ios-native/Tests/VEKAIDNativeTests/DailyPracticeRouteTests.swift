import XCTest
@testable import VEKAIDNative

final class DailyPracticeRouteTests: XCTestCase {
    func testPracticeRouteRequiresCanonicalKnownQuestion() throws {
        let base = "vekaid-academy://practice/"
        let valid = try XCTUnwrap(URL(string: base + "1000"))
        XCTAssertEqual(DailyPracticeRoute(url: valid)?.id, 1000)
        for value in ["0000", "1000?edit=1", "1000#other", "01000", "1000/"] {
            let url = try XCTUnwrap(URL(string: base + value))
            XCTAssertNil(DailyPracticeRoute(url: url))
        }
        XCTAssertNil(DailyPracticeRoute(url: try XCTUnwrap(URL(string: "https://practice/1000"))))
    }
}
