import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeClaudeObservationsCopyTests: XCTestCase {
    func testAllShellLocalesPreserveDistinctReportedStatusesAndSources() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(NativeClaudeObservationsCopy.supportedLocales, locales)
        let english = NativeShellLocale.resolve("en", systemIdentifier: "en_US")
        let sources: [NativeClaudeObservations.Source] = [.userScreenshot, .manualExport, .githubReport]
        for locale in locales {
            let language = NativeShellLocale.resolve(locale, systemIdentifier: "en_US")
            XCTAssertTrue(NativeClaudeObservationsCopy.isComplete(locale), locale)
            let statuses = NativeClaudeObservations.Status.allCases.map { NativeClaudeObservationsCopy.status($0, language) }
            XCTAssertEqual(Set(statuses).count, NativeClaudeObservations.Status.allCases.count, locale)
            XCTAssertEqual(Set(sources.map { NativeClaudeObservationsCopy.source($0, language) }).count, 3, locale)
            if locale != "en" {
                for key in NativeClaudeObservationsCopy.Key.allCases {
                    XCTAssertNotEqual(NativeClaudeObservationsCopy.text(key, language),
                                      NativeClaudeObservationsCopy.text(key, english), locale)
                }
            }
        }
        let french = NativeShellLocale.resolve("fr", systemIdentifier: "fr_FR")
        XCTAssertEqual(NativeClaudeObservationsCopy.text(.title, french), "Sessions Claude")
        XCTAssertEqual(NativeClaudeObservationsCopy.status(.completedReported, english), "Reported complete")
        XCTAssertEqual(NativeClaudeObservationsCopy.source(.userScreenshot, english), "Reported source: user screenshot")
    }

    func testReadOnlyNotLiveDisclosureAndNextStepNotExecuted() {
        for (locale, noConnection, noExecution) in [
            ("fr", "Pas de connexion à Claude ni de commande envoyée", "non exécutée"),
            ("en", "No connection to Claude and no commands sent", "not executed"),
            ("es", "No se conectó con Claude ni se enviaron comandos", "no ejecutado"),
            ("ar", "لا اتصال بـ Claude ولم تُرسَل أي أوامر", "لم تُنفّذ"),
            ("zh-Hans", "不会连接 Claude，也不会发送命令", "未执行")
        ] {
            let language = NativeShellLocale.resolve(locale, systemIdentifier: "en_US")
            XCTAssertTrue(NativeClaudeObservationsCopy.text(.introduction, language).contains(noConnection), locale)
            XCTAssertTrue(NativeClaudeObservationsCopy.text(.nextNotRun, language).contains(noExecution), locale)
        }
    }
}
