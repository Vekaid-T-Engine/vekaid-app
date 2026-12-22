import XCTest
@testable import VEKAIDNative
final class NativeUpdateCenterTests: XCTestCase {
    func testAllSupportedLanguagesHaveCopy() {
        for language in NativeShellLocale.supported {
            XCTAssertTrue(NativeUpdateCenter.isComplete(language), language)
        }
    }
    func testVersionRequiresBothValues() {
        XCTAssertNil(NativeUpdateCenter.version(nil, "23"))
        XCTAssertNil(NativeUpdateCenter.version("1.0", ""))
        XCTAssertEqual(NativeUpdateCenter.version("1.0.0", "23"), "\u{2068}1.0.0 (23)\u{2069}")
    }
    func testOfficialBuildURL() {
        XCTAssertEqual(NativeUpdateCenter.officialBuilds.absoluteString, "https://github.com/Vekaid-T-Engine/vekaid-app/actions")
    }
}
