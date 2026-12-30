import Foundation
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
        for language in NativeShellLocale.supported {
            XCTAssertFalse(NativeBriefingSpeech.backgroundLabel(language).isEmpty, language)
            XCTAssertFalse(NativeBriefingSpeech.backgroundUnavailableLabel(language).isEmpty, language)
        }
        XCTAssertEqual(NativeBriefingSpeech.backgroundLabel("de"), "Bei gesperrtem Bildschirm weiterlesen")
    }
    func testNaturalBlockQueueKeepsCanonicalIDsAndUTF16Offsets() {
        let content = NativeBriefingContent(title: "标题", category: "Excluded", summary: "概要。",
            sections: [.init(heading: " ", body: "中文和😀。"), .init(heading: "En bref", body: "À retenir !")],
            language: "zh-Hans")
        let blocks = NativeBriefingSpeech.blocks(for: content)
        XCTAssertEqual(blocks.map(\.id), [0, 1, 3, 4, 5])
        XCTAssertEqual(blocks[0].visibleLength, 2)
        XCTAssertEqual(blocks[1].text, "概要。")
        XCTAssertEqual(blocks[2].visibleLength, ("中文和😀。" as NSString).length)
        XCTAssertTrue(blocks[3].heading)
        XCTAssertFalse(blocks[2].heading)
        for index in 1..<blocks.count {
            XCTAssertEqual(blocks[index].offset, blocks[index - 1].offset + (blocks[index - 1].text as NSString).length + 2)
        }
    }

    func testVoiceSampleAndQualityLabelsForEverySupportedLanguage() {
        for language in NativeShellLocale.supported {
            for index in 0...8 {
                XCTAssertFalse(NativeBriefingSpeech.voiceLabel(language, index: index).isEmpty)
            }
        }
        XCTAssertEqual(NativeBriefingSpeech.voiceLabel("fr", index: 3), "Voix premium")
        XCTAssertTrue(NativeBriefingSpeech.voiceLabel("zh-Hans", index: 8).contains("欢迎"))
    }
}
