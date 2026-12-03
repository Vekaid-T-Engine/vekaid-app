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
