import XCTest
@testable import VEKAIDNative

final class NativeCommandTests: XCTestCase {
    private func language(_ identifier: String) -> NativeShellLocale {
        NativeShellLocale.resolve(identifier, systemIdentifier: identifier)
    }

    func testAllRoutesAreUniqueAndAvailableOffline() {
        let french = language("fr")
        XCTAssertEqual(NativeCommand.results(" ", language: french), NativeCommand.allCases)
        XCTAssertEqual(Set(NativeCommand.allCases.map(\.id)).count, NativeCommand.allCases.count)
        XCTAssertTrue(NativeCommand.allCases.allSatisfy { !$0.title(french).isEmpty && !$0.symbol.isEmpty })
    }

    func testMatchesAccentInsensitiveAndMultipleWords() {
        let spanish = language("es")
        XCTAssertEqual(NativeCommand.results("  projets RÔLES ", language: spanish), [.ecosystem])
        XCTAssertEqual(NativeCommand.results("securite maintenance", language: spanish), [.guardian])
        XCTAssertEqual(NativeCommand.results("github improbable", language: spanish), [])
    }

    func testUsesUserLocaleAndPreservesNonLatinText() {
        XCTAssertEqual(NativeCommand.results("学習", language: language("ja")), [.academy])
        XCTAssertEqual(NativeCommand.results("الأكاديمية", language: language("ar")), [.academy])
        for code in NativeShellLocale.supported {
            let locale = language(code)
            let copy = NativeCommandCopy(locale)
            XCTAssertFalse(copy.title.isEmpty)
            XCTAssertFalse(copy.empty.isEmpty)
            XCTAssertFalse(copy.close.isEmpty)
            XCTAssertTrue(NativeCommand.results(NativeCommand.academy.title(locale), language: locale).contains(.academy))
        }
    }

    func testSearchCannotInvokeWritesAndHasDeterministicFirstResult() {
        let english = language("en")
        XCTAssertEqual(NativeCommand.results("delete data", language: english), [])
        XCTAssertEqual(NativeCommand.results("GitHub", language: english).first, .github)
        XCTAssertEqual(NativeCommand.results(String(repeating: "x", count: 10_000), language: english), [])
    }
    func testEditorialDestinationsSearchInAllSixteenLocales() {
        let additions: [NativeCommand] = [.projects, .agents, .evidence, .studio, .release]
        XCTAssertEqual(NativeShellLocale.supported.count, 16)
        for code in NativeShellLocale.supported {
            let locale = language(code)
            for route in additions {
                XCTAssertTrue(NativeCommand.results(route.title(locale), language: locale).contains(route), "\(code): \(route)")
            }
        }
        XCTAssertEqual(NativeCommand.results("技能与佐证", language: language("zh-Hans")), [.evidence])
        XCTAssertEqual(NativeCommand.results("الوكلاء", language: language("ar")).first, .agents)
        XCTAssertEqual(NativeCommand.results("publication checklist", language: language("fr")), [.release])
    }

    func testSecurityAndCertificationsAreSeparateDestinationsAcrossAllLocales() {
        for code in NativeShellLocale.supported {
            let locale = language(code)
            XCTAssertEqual(NativeCommand.results(NativeCommand.security.title(locale), language: locale).first, .security, code)
            XCTAssertEqual(NativeCommand.results(NativeCommand.certifications.title(locale), language: locale).first, .certifications, code)
        }
        XCTAssertEqual(NativeCommand.results("securite", language: language("fr")).first, .security)
        XCTAssertEqual(NativeCommand.results("certification center", language: language("fr")).first, .certifications)
        XCTAssertEqual(NativeCommand.results("认证中心", language: language("zh-Hans")).first, .certifications)
        XCTAssertEqual(NativeCommand.results("مركز الأمان", language: language("ar")).first, .security)
    }

    func testSecondBrainHasItsOwnReadOnlyNavigationResult() {
        for code in NativeShellLocale.supported {
            let locale = language(code)
            XCTAssertEqual(NativeCommand.results("Second Brain", language: locale).first, .secondBrain)
        }
        XCTAssertEqual(NativeCommand.results("workspace sauvegarde", language: language("fr")), [.workspace])
        XCTAssertTrue(NativeCommand.results("supprimer notes", language: language("fr")).isEmpty)
    }

}
