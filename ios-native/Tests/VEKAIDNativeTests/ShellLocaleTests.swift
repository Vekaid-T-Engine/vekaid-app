import XCTest
@testable import VEKAIDNative

final class ShellLocaleTests: XCTestCase {
    func testEveryAcademyLanguageHasAllNamedShellStrings() throws {
        let academy = try AcademyCatalog.index()
        XCTAssertEqual(NativeShellLocale.supported.count, 16)
        XCTAssertEqual(Set(NativeShellLocale.supported), Set(academy.locales))
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeShellLocale.hasCompleteShellCopy(code), code)
            let language = NativeShellLocale.resolve(code, systemIdentifier: "en")
            XCTAssertEqual(language.identifier, code)
            XCTAssertEqual(language.isRightToLeft, code == "ar")
        }
    }

    func testExplicitChoiceAndHonestSystemFallbacks() {
        for (explicit, system, want) in [
            ("ar", "en-US", "ar"), ("zh-Hans", "fr-FR", "zh-Hans"),
            ("", "zh_CN", "zh-Hans"), ("", "zh-Hant-HK", "fr"),
            ("", "es_MX", "es"), ("", "ar_EG", "ar"),
            ("invalid", "de-CH", "de"), ("", "sv-SE", "fr")
        ] {
            XCTAssertEqual(NativeShellLocale.resolve(explicit, systemIdentifier: system).identifier, want)
        }
    }

    /// The five dock labels share one row on a 393 pt iPhone. Screenshots from the CI journey
    /// show 12 characters at full size ("Monitoraggio") while 14 ("Acompanhamento") are scaled
    /// down until hard to read, so a longer label must be shortened in the copy, not by scaling.
    func testDockLabelsFitWithoutShrinkingInEveryLanguage() {
        let dock: [NativeShellKey] = [.home, .work, .academy, .intel, .you]
        for code in NativeShellLocale.supported {
            let language = NativeShellLocale.resolve(code, systemIdentifier: "en")
            for key in dock {
                let label = language.text(key)
                XCTAssertFalse(label.isEmpty, "\(code) \(key)")
                XCTAssertLessThanOrEqual(label.count, 12, "\(code) dock label too long: \(label)")
            }
        }
        XCTAssertEqual(NativeShellLocale.resolve("pt", systemIdentifier: "en").text(.intel), "Seguimento")
    }

    func testCJKAndArabicAreRealLabelsAndCountsMatchSystemDigits() {
        let zh = NativeShellLocale.resolve("zh-Hans", systemIdentifier: "en")
        let ar = NativeShellLocale.resolve("ar", systemIdentifier: "en")
        XCTAssertEqual(zh.text(.missionControl), "任务中心")
        XCTAssertEqual(ar.text(.quickAccess), "وصول سريع")
        XCTAssertTrue(ar.activeMissionCount(14).contains("\u{2068}"))
        XCTAssertTrue(ar.activeMissionCount(14).hasSuffix("\u{2069}"))
        XCTAssertEqual(NativeShellLocale.preferenceKey, "vekaid.native.academy.locale.v1")
    }
}
