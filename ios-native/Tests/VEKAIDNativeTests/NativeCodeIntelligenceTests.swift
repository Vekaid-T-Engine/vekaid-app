import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeCodeIntelligenceTests: XCTestCase {
    func testRealWebRuleAndLocaleTablesWereFullyPreserved() {
        XCTAssertEqual(NativeCodeIntelligence.validRuleCount, 25)
        XCTAssertEqual(NativeCodeIntelligence.validWarningCount, 5)
        XCTAssertEqual(Set(NativeCodeRuleBook.copy.keys), Set(NativeShellLocale.supported))
        for values in NativeCodeRuleBook.copy.values {
            XCTAssertEqual(values.count, 35)
        }
    }

    func testBenignLinesAreExplainedWithoutExecutingAndPreserveOriginalNumbers() throws {
        let snippet = "const lesson = 3;\r\n\r\nconsole.log(lesson);"
        let report = try NativeCodeIntelligence.analysis(snippet, selection: .auto, locale: "fr")
        XCTAssertEqual(report.language, .javascript)
        XCTAssertEqual(report.lines.map(\.id), [1, 3])
        XCTAssertEqual(report.recognized, 2)
        XCTAssertTrue(report.lines[0].explanation.contains("variable"))
        XCTAssertTrue(report.warnings.isEmpty)
    }

    func testSecretLikeValuesAreMaskedAndLanguageOverrideWorks() throws {
        let synthetic = "password = 'fictional-test-value'"
        let report = try NativeCodeIntelligence.analysis(synthetic, selection: .python, locale: "zh-Hans")
        XCTAssertEqual(report.language, .python)
        XCTAssertTrue(report.containsPotentialSecret)
        XCTAssertEqual(report.lines.first?.text, "••••••")
        XCTAssertFalse(report.warnings.joined().contains(synthetic))
    }

    func testUnknownAndMixedRemainUnverifiedAndInputIsBounded() throws {
        XCTAssertNil(try NativeCodeIntelligence.analysis("nonsense", selection: .auto, locale: "en").language)
        XCTAssertNil(try NativeCodeIntelligence.analysis("print(1)\nconst n=2", selection: .auto, locale: "en").language)
        XCTAssertThrowsError(try NativeCodeIntelligence.analysis(" ", selection: .auto, locale: "fr"))
        XCTAssertThrowsError(try NativeCodeIntelligence.analysis(String(repeating: "a", count: 20_001), selection: .auto, locale: "fr"))
        XCTAssertThrowsError(try NativeCodeIntelligence.analysis(String(repeating: "a\n", count: 700), selection: .auto, locale: "fr"))
    }
}
