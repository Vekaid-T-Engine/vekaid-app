import XCTest
@testable import VEKAIDNative

final class NativeTouchTargetsTests: XCTestCase {
    func testOnlyEnlargesControlsAndOnlyWhenRequested() {
        for base: CGFloat in [44, 48, 56, 70] {
            XCTAssertEqual(NativeTouchTargets.minimum(base, enlarged: false), base)
            XCTAssertEqual(NativeTouchTargets.minimum(base, enlarged: true), max(base, 56))
        }
    }

    func testLabelsFromWebCoverAllSupportedLanguages() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeTouchTargets.hasCopy(locale), locale)
            XCTAssertFalse(NativeTouchTargets.title(locale).isEmpty)
            XCTAssertFalse(NativeTouchTargets.resetTitle(locale).isEmpty)
        }
    }
}
