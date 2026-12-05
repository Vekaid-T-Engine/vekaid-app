import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeReleaseCopyTests: XCTestCase {
    func testEveryLocaleHasCompleteReleaseAndStudioCopy() {
        let standardized: Set<NativeReleaseCheck> = [.robots, .sitemap, .searchConsole]
        for id in NativeShellLocale.supported {
            let language = NativeShellLocale.resolve(id, systemIdentifier: "en_US")
            XCTAssertEqual(language.identifier, id)
            XCTAssertTrue(NativeReleaseCopy.isComplete(id), id)
            let english = NativeShellLocale.resolve("en", systemIdentifier: "en_US")
            for key in NativeReleaseCopy.Key.allCases {
                let text = NativeReleaseCopy.text(key, language: language)
                XCTAssertFalse(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if id != "en", id != "fr" {
                    XCTAssertNotEqual(text, NativeReleaseCopy.text(key, language: english), "\(id): \(key)")
                }
            }
            for entry in NativeReleaseCheck.allCases {
                let value = NativeReleaseCopy.check(entry, language: language)
                XCTAssertFalse(value.title.isEmpty)
                XCTAssertFalse(value.detail.isEmpty)
                if id != "en", id != "fr" {
                    XCTAssertNotEqual(value.detail, entry.copy(french: false).detail)
                    if !standardized.contains(entry) {
                        XCTAssertNotEqual(value.title, entry.copy(french: false).title)
                    }
                }
            }
        }
    }

    func testBaseCopyAndStoredCanonicalTitleRemainIdentical() throws {
        for id in ["fr", "en"] {
            let language = NativeShellLocale.resolve(id, systemIdentifier: "ar_SA")
            for entry in NativeReleaseCheck.allCases {
                let expected = entry.copy(french: id == "fr")
                let presented = NativeReleaseCopy.check(entry, language: language)
                XCTAssertEqual(presented.title, expected.title)
                XCTAssertEqual(presented.detail, expected.detail)
                let stored = try XCTUnwrap(try NativeReleaseChecklist.set(entry, done: true, entries: []).first)
                XCTAssertEqual(stored.id, entry)
                XCTAssertEqual(stored.title, entry.copy(french: true).title)
            }
        }
    }

    func testPreviewSeparatesLocalizedCountsInArabic() {
        let locale = NativeShellLocale.resolve("ar", systemIdentifier: "fr_FR")
        let preview = NativeReleaseCopy.preview(added: 12, kept: 5, language: locale)
        XCTAssertTrue(preview.contains("للإضافة"))
        XCTAssertTrue(preview.contains("محفوظة"))
        XCTAssertEqual(preview.filter { $0 == "\u{2068}" }.count, 2)
        XCTAssertEqual(preview.filter { $0 == "\u{2069}" }.count, 2)
        let groups = preview.components(separatedBy: "\u{2068}").dropFirst().compactMap { $0.split(separator: "\u{2069}").first }
        XCTAssertEqual(groups.map { $0.compactMap(\.wholeNumberValue) }, [[1, 2], [5]])
    }
}
