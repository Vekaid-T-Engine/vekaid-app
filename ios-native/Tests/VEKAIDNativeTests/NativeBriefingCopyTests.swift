import XCTest
@testable import VEKAIDNative

final class NativeBriefingCopyTests: XCTestCase {
    func testBriefingCopyCoversAllSixteenLocalesWithoutEmptyOrRawKeys() {
        XCTAssertEqual(NativeBriefingCopy.locales, Set(NativeShellLocale.supported))
        XCTAssertEqual(NativeBriefingCopy.locales.count, 16)
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeBriefingCopy.hasCompleteCopy(code), code)
            for key in NativeBriefingCopy.Key.allCases {
                let value = NativeBriefingCopy.text(key, code)
                XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(code) \(key)")
            }
        }
    }

    func testBriefingCountsAreLocalizedAndAllPlaceholdersAreReplaced() {
        for code in NativeShellLocale.supported {
            let locale = NativeShellLocale.resolve(code, systemIdentifier: code).locale
            let published = NativeBriefingCopy.published(7, code)
            let unread = NativeBriefingCopy.unreadStories(3, code)
            let partial = NativeBriefingCopy.partialEdition(7, total: 15, code)
            XCTAssertTrue(published.contains(NativeLocalizedCount.isolated(7, locale: locale)), code)
            XCTAssertTrue(unread.contains(NativeLocalizedCount.isolated(3, locale: locale)), code)
            XCTAssertTrue(partial.contains(NativeLocalizedCount.isolated(7, locale: locale)), code)
            XCTAssertTrue(partial.contains(NativeLocalizedCount.isolated(15, locale: locale)), code)
            for value in [published, unread, partial] {
                XCTAssertFalse(value.contains("{count}"), code)
                XCTAssertFalse(value.contains("{total}"), code)
            }
        }
    }
}
