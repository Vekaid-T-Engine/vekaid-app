import XCTest
@testable import VEKAIDNative

final class NativeReadingModeTests: XCTestCase {
    func testReadingModeUsesAllShellLocalesAndLeavesDefaultSpacingUnchanged() {
        let translations = NativeShellLocale.supported.map(NativeReadingMode.label)
        XCTAssertEqual(Set(translations).count, 16)
        XCTAssertEqual(NativeReadingMode.label("zh-Hans"), "简化阅读")
        XCTAssertEqual(NativeReadingMode.label("ar"), "قراءة مبسطة")
        XCTAssertEqual(NativeReadingMode.label(""), "Lecture simplifiée")
        XCTAssertEqual(NativeReadingMode.lineSpacing(false), 0)
        XCTAssertGreaterThan(NativeReadingMode.lineSpacing(true), 0)
    }
}
