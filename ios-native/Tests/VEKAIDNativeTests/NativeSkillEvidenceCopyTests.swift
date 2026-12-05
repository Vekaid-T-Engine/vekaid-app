import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeSkillEvidenceCopyTests: XCTestCase {
    private func language(_ code: String) -> NativeShellLocale {
        NativeShellLocale.resolve(code, systemIdentifier: "en_US")
    }

    func testAllSixteenLocalesHaveCompleteRegisterAndDetailCopy() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(NativeSkillEvidenceCopy.supportedLocales, locales)
        let english = language("en")
        let sameAcrossLanguages: [NativeSkillEvidenceCopy.Key] = [.type, .pullRequest, .test, .project]
        for locale in locales {
            XCTAssertTrue(NativeSkillEvidenceCopy.isComplete(locale), locale)
            let current = language(locale)
            for key in NativeSkillEvidenceCopy.Key.allCases {
                let text = NativeSkillEvidenceCopy.text(key, current)
                XCTAssertFalse(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if locale != "en", !sameAcrossLanguages.contains(key) {
                    XCTAssertNotEqual(text, NativeSkillEvidenceCopy.text(key, english), "\(locale) \(key)")
                }
            }
        }
        let simplifiedChinese = language("zh-Hans")
        XCTAssertEqual(NativeSkillEvidenceCopy.skillTitle(.security, simplifiedChinese), "安全")
        XCTAssertEqual(NativeSkillEvidenceCopy.skillTitle(.networks, simplifiedChinese), "计算机网络")
        XCTAssertEqual(NativeSkillEvidenceCopy.kindTitle(.lab, simplifiedChinese), "可复现的实验")
        XCTAssertEqual(NativeSkillEvidenceCopy.text(.save, simplifiedChinese), "保存佐证")
    }

    func testFrenchAndEnglishPresentationPreservesPreviousModelNames() {
        for locale in ["fr", "en"] {
            let current = language(locale)
            for skill in NativeSkill.allCases {
                XCTAssertEqual(NativeSkillEvidenceCopy.skillTitle(skill, current), skill.title(french: locale == "fr"))
            }
            for kind in NativeEvidenceKind.allCases {
                XCTAssertEqual(NativeSkillEvidenceCopy.kindTitle(kind, current), kind.title(french: locale == "fr"))
            }
        }
    }

    func testLocalizedLabelsDoNotReplaceWebValuesOrUserProof() throws {
        let evidence = try NativeEvidenceRegister.make(skill: .networks, kind: .explanation,
                                                      proof: "Test de connectivité", reference: "ref 01")
        let raw = try JSONSerialization.jsonObject(with: JSONEncoder().encode(evidence)) as? [String: String]
        XCTAssertEqual(raw?["skill"], "Réseaux")
        XCTAssertEqual(raw?["source"], "Explication technique")
        XCTAssertEqual(raw?["proof"], "Test de connectivité")
        XCTAssertEqual(raw?["ref"], "ref 01")
        XCTAssertNotEqual(NativeSkillEvidenceCopy.kindTitle(.explanation, language("ar")), raw?["source"])
    }
}
