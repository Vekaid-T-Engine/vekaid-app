import XCTest
@testable import VEKAIDNative

final class NativeBriefingLabelsTests: XCTestCase {
    func testFreshnessAndProvenanceCopyDoesNotFallBackToFrench() {
        let keys = [
            "Veille", "Recharger", "Édition intégrée à l’application · briefing-live 34dbf3d",
            "Dernière vérification", "Édition validée, mais la copie locale n’a pas pu être enregistrée.",
            "Première édition en attente", "Vérification des mises à jour…", "Copie locale", "Synchronisée",
            "Article en français : traduction non disponible"
        ]
        for locale in NativeBriefingEdition.localeTags {
            if locale == "fr" { continue }
            for key in keys {
                let copy = NativeBriefingLabels.lookup(key, language: locale)
                XCTAssertNotEqual(copy, key, "\(locale): \(key)")
                XCTAssertFalse(copy.isEmpty)
            }
            let source = NativeBriefingLabels.lookup(keys[2], language: locale)
            XCTAssertTrue(source.contains("briefing-live 34dbf3d"), locale)
        }
        XCTAssertEqual(NativeBriefingLabels.lookup("Veille", language: "fr"), "Veille")
        XCTAssertEqual(NativeBriefingSource.live.label, "GitHub · briefing-live")
        XCTAssertEqual(NativeBriefingSource.pages.label, "GitHub Pages")
    }

    func testFailureCopyInAllLocalesPreservesExplanations() {
        let reasons: [NativeBriefingFailure] = [.rateLimited, .malformed, .oversized, .deniedOrigin, .connection, .unexpectedHTTP, .cache]
        for locale in NativeBriefingEdition.localeTags {
            let statuses = reasons.map { NativeBriefingLabels.failure($0, language: locale) }
            XCTAssertEqual(Set(statuses).count, 5, locale)
            if locale == "fr" { continue }
            for reason in reasons {
                XCTAssertNotEqual(NativeBriefingLabels.failure(reason, language: locale),
                                  NativeBriefingLabels.failure(reason, language: "fr"), locale)
            }
        }
        let invalid = NativeBriefingLabels.failure(.malformed, language: "en")
        XCTAssertTrue(invalid.contains("The last valid edition is kept"))
        XCTAssertEqual(NativeBriefingLabels.failure(.deniedOrigin, language: "zh-Hans"),
                       "地址或重定向已被拒绝。")
    }
}
