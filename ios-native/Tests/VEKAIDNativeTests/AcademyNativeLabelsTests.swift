import XCTest
@testable import VEKAIDNative

final class AcademyNativeLabelsTests: XCTestCase {
    /// Every Academy label left in French by the pinned web data is translated natively in the
    /// 15 other languages; placeholders survive; French is unchanged; the generated packs are not.
    func testFallbackLabelsAreTranslatedInEveryOtherLanguage() throws {
        let index = try AcademyCatalog.index()
        XCTAssertEqual(AcademyNativeLabels.locales, Set(index.locales).subtracting(["fr"]))
        for code in index.locales {
            let language = try AcademyCatalog.language(code, index: index)
            for key in AcademyNativeLabels.keys {
                XCTAssertNotNil(language.ui[key], "\(code): \(key) is a generated label")
                let text = language.text(key)
                if code == "fr" {
                    XCTAssertEqual(text, key)
                } else {
                    XCTAssertNotEqual(text, key, "\(code): \(key)")
                    XCTAssertEqual(text.contains("{n}"), key.contains("{n}"), "\(code): \(key)")
                }
            }
            XCTAssertFalse(language.label("Correct. Prochaine révision dans {n} jour(s).", numbers: [3]).contains("{n}"))
        }
    }
}
