import XCTest
@testable import VEKAIDNative

final class NativeBriefingSpeechTests: XCTestCase {
    func testSpokenTextIsTheRealWrittenContentInOrder() {
        let content = NativeBriefingContent(title: " Titre ", category: "Exclu",
            summary: "Résumé", sections: [.init(heading: "Comprendre", body: "Premier texte."),
                                            .init(heading: " ", body: "Second texte.")], language: "fr")
        XCTAssertEqual(NativeBriefingSpeech.text(for: content),
                       "Titre\n\nRésumé\n\nComprendre\n\nPremier texte.\n\nSecond texte.")
    }

    func testVoiceRemainsInTheArticleLanguageAndScript() {
        XCTAssertEqual(NativeBriefingSpeech.voiceIndex(language: "fr-FR", candidates: ["fr-CA", "fr_FR"]), 1)
        XCTAssertEqual(NativeBriefingSpeech.voiceIndex(language: "fr", candidates: ["en-US", "fr-CA"]), 1)
        XCTAssertNil(NativeBriefingSpeech.voiceIndex(language: "fr", candidates: ["en-US"]))
        XCTAssertEqual(NativeBriefingSpeech.voiceIndex(language: "zh-Hans", candidates: ["zh-TW", "zh-CN"]), 1)
        XCTAssertNil(NativeBriefingSpeech.voiceIndex(language: "zh-Hans", candidates: ["zh-TW", "en-US"]))
        XCTAssertEqual(NativeBriefingSpeech.voiceIndex(language: "zh-Hant", candidates: ["zh-CN", "zh-TW"]), 1)
    }

    func testWebControlsHaveCopyForAllSupportedShellLanguages() {
        for language in NativeShellLocale.supported {
            XCTAssertTrue(NativeBriefingSpeech.hasCopy(language), language)
            XCTAssertNotEqual(NativeBriefingSpeech.title(language, stopping: false),
                              NativeBriefingSpeech.title(language, stopping: true))
        }
        XCTAssertEqual(NativeBriefingSpeech.title("zh-Hans", stopping: false), "朗读")
        XCTAssertEqual(NativeBriefingSpeech.title("fr", stopping: true), "Arrêter")
    }
}
