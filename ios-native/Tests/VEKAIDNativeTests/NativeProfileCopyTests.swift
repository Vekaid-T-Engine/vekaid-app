import XCTest
@testable import VEKAIDNative

final class NativeProfileCopyTests: XCTestCase {
    func testEveryProfileLabelHasExplicitLocaleCoverage() {
        let locales = NativeShellLocale.supported
        XCTAssertEqual(NativeProfileCopy.supportedLocales, Set(locales))
        for locale in locales {
            for key in NativeProfileCopy.Key.allCases {
                XCTAssertFalse(NativeProfileCopy.text(key, locale).isEmpty)
            }
        }
        XCTAssertEqual(NativeProfileCopy.text(.title, "unknown"), "Local profile")
        XCTAssertEqual(NativeProfileCopy.text(.title, "zh-Hans"), "本地个人资料")
        XCTAssertEqual(NativeProfileCopy.text(.github, "ar"), "هوية GitHub")
    }
}
