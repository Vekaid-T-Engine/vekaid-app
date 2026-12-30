import XCTest
@testable import VEKAIDNative

final class NativeAuthCopyTests: XCTestCase {
    func testAuthCopyIsCompleteInSixteenLanguages() {
        XCTAssertEqual(NativeAuthCopy.locales.count, 16)
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeAuthCopy.hasCompleteCopy(code), code)
            for key in NativeAuthCopy.Key.allCases {
                XCTAssertFalse(NativeAuthCopy.text(key, code).isEmpty, "\(code) \(key)")
            }
        }
    }
}
