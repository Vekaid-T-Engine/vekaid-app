import XCTest
@testable import VEKAIDNative

final class NativeTextScaleTests: XCTestCase {
    func testAppPreferenceNeverShrinksSystemAccessibilitySizes() {
        for size in 0...12 {
            XCTAssertEqual(NativeTextScale.system.resolved(system: size, larger: 4, largest: 6), size)
            XCTAssertEqual(NativeTextScale.larger.resolved(system: size, larger: 4, largest: 6), max(size, 4))
            XCTAssertEqual(NativeTextScale.largest.resolved(system: size, larger: 4, largest: 6), max(size, 6))
        }
    }

    func testTextScaleOptionsAreLocalizedForEveryShellLanguage() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeTextScale.complete(locale), locale)
            let options = NativeTextScale.allCases.map { NativeTextScale.text($0.label, locale: locale) }
            XCTAssertEqual(Set(options).count, NativeTextScale.allCases.count, locale)
        }
        XCTAssertEqual(NativeTextScale.text(.system, locale: "zh-Hans"), "跟随 iOS")
    }
}
