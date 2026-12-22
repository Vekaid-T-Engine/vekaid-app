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
                    // The native translation is what the learner reads. It may equal the French word
                    // when both languages share it ("Source" in English): compare with the table.
                    let expected = try XCTUnwrap(AcademyNativeLabels.text(key, locale: code), "\(code): \(key)")
                    XCTAssertEqual(text, expected, "\(code): \(key)")
                    XCTAssertEqual(text.contains("{n}"), key.contains("{n}"), "\(code): \(key)")
                }
            }
            XCTAssertFalse(language.label("Correct. Prochaine révision dans {n} jour(s).", numbers: [3]).contains("{n}"))
            if code != "fr" {
                XCTAssertNotEqual(language.text("Aucun résultat"), "Aucun résultat", code)
            }
        }
    }
}
