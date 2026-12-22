import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeSecurityEvidenceCopyTests: XCTestCase {
    func testEveryShellLanguageHasFullSecurityCopyAndOneExitCode() {
        var titles = Set<String>()
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeSecurityEvidenceCopy.hasCompleteCopy(code), code)
            let localized = NativeSecurityEvidenceCopy.text(.workflowFailure, code)
            XCTAssertEqual(localized.components(separatedBy: "{code}").count, 2, code)
            let locale = NativeShellLocale.resolve(code, systemIdentifier: "en")
            let rendered = NativeSecurityEvidenceCopy.workflowFailure(language: locale)
            XCTAssertFalse(rendered.contains("{code}"), code)
            XCTAssertTrue(rendered.contains(NativeSecurityEvidence.workflowExitCode.formatted(.number.locale(locale.locale))), code)
            titles.insert(NativeSecurityEvidenceCopy.text(.title, code))
        }
        XCTAssertEqual(titles.count, 16)
    }

    func testChineseAndArabicKeepHistoricalFailureSeparateFromLiveMeasurement() {
        XCTAssertTrue(NativeSecurityEvidenceCopy.text(.historic, "zh-Hans").contains("不检查你的设备"))
        XCTAssertTrue(NativeSecurityEvidenceCopy.text(.passive, "zh-Hans").contains("不代表已确认的漏洞"))
        let ar = NativeShellLocale.resolve("ar", systemIdentifier: "en")
        let exit = NativeSecurityEvidence.workflowExitCode.formatted(.number.locale(ar.locale))
        XCTAssertTrue(NativeSecurityEvidenceCopy.workflowFailure(language: ar).contains("\u{2068}" + exit + "\u{2069}"))
        XCTAssertEqual(NativeSecurityEvidenceCopy.text(.title, "unknown"), "Security Center")
    }
}
