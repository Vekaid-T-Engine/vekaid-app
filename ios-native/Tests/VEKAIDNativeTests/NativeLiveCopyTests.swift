import XCTest
@testable import VEKAIDNative

final class NativeLiveCopyTests: XCTestCase {
    func testConnectionAndObservationCopyInAllSixteenShellLanguages() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeLiveCopy.hasCompleteCopy(locale), locale)
            XCTAssertNotEqual(NativeLiveCopy.text(.received, locale), NativeLiveCopy.text(.unavailable, locale), locale)
            XCTAssertNotEqual(NativeLiveCopy.text(.unpaired, locale), NativeLiveCopy.text(.keyRejected, locale), locale)
        }
        for locale in NativeShellLocale.supported where locale != "en" {
            for key in NativeLiveCopy.Key.allCases where key.rawValue >= NativeLiveCopy.Key.invitation.rawValue {
                XCTAssertNotEqual(NativeLiveCopy.text(key, locale), NativeLiveCopy.text(key, "en"), locale)
            }
        }
        XCTAssertEqual(NativeLiveCopy.text(.offline, "zh-Hans"), "离线 Windows 报告")
        XCTAssertTrue(NativeLiveCopy.text(.provenance, "zh-Hans").contains("不能证明"))
        XCTAssertTrue(NativeLiveCopy.text(.keyRejected, "ar").contains("دعوة جديدة"))
    }

    func testPollingBackoffIsBoundedAndResetsAfterRecovery() {
        var policy = NativeBridgeRetry()
        XCTAssertEqual(policy.delayNanoseconds, 15_000_000_000)
        policy.failed()
        XCTAssertEqual(policy.delayNanoseconds, 30_000_000_000)
        for _ in 0..<20 { policy.failed() }
        XCTAssertEqual(policy.delayNanoseconds, 60_000_000_000)
        policy.recovered()
        XCTAssertEqual(policy.failures, 0)
        XCTAssertEqual(policy.delayNanoseconds, 15_000_000_000)
    }
}
