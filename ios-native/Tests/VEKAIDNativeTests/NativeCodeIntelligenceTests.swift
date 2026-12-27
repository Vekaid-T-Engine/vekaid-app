import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeCodeIntelligenceTests: XCTestCase {
    func testContextualGuidanceCoversEverySupportedLocale() throws {
        let table = NativeCodeRuleBook.guidanceCopy
        XCTAssertEqual(Set(table.keys), Set(NativeShellLocale.supported))
        let french = try XCTUnwrap(table["fr"])
        let english = try XCTUnwrap(table["en"])
        XCTAssertEqual(french.count, 44)
        XCTAssertEqual(english.count, french.count)
        XCTAssertEqual(Set(french).count, french.count)
        for (locale, row) in table {
            XCTAssertEqual(row.count, french.count, locale)
            for (index, value) in row.enumerated() {
                XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                guard french.indices.contains(index), english.indices.contains(index) else { continue }
                XCTAssertEqual(NativeCodeRuleBook.text(french[index], english[index], locale: locale), value)
            }
        }
    }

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

    func testRecordedPythonAssignmentsHaveLocalizedExplanations() throws {
        XCTAssertEqual(NativeCodeIntelligence.validPythonRuleCount, 7)
        XCTAssertEqual(Set(NativeCodeRuleBook.pythonCopy.keys), Set(NativeShellLocale.supported))
        for values in NativeCodeRuleBook.pythonCopy.values { XCTAssertEqual(values.count, 3) }
        let snippet = "def move():\n    char_count[s[start_index]] += 1\n    target_chars_remaining += 1\n    start_index += 1\n    char_count[s[start_index]] = 0"
        let report = try NativeCodeIntelligence.analysis(snippet, selection: .auto, locale: "fr")
        XCTAssertEqual(report.language, .python)
        XCTAssertEqual(report.recognized, 5)
        XCTAssertTrue(report.lines[1].explanation.contains("Met à jour"))
        XCTAssertTrue(report.lines[4].explanation.contains("index"))
        let unrelated = try NativeCodeIntelligence.analysis("start_index += 1", selection: .sql, locale: "en")
        XCTAssertEqual(unrelated.recognized, 0)
        let comment = try NativeCodeIntelligence.analysis("# start_index += 1", selection: .python, locale: "en")
        XCTAssertEqual(comment.recognized, 0)
        let comparison = try NativeCodeIntelligence.analysis("values[i] == 1", selection: .python, locale: "en")
        XCTAssertEqual(comparison.recognized, 0)
    }

    func testPythonStructureAndConservativeCopyWarnings() throws {
        let snippet = "class Solution:\n    def run(self, items):\n        for i, value in enumerate(items):\n            if i = 3:\n                break\n        return None"
        let report = try NativeCodeIntelligence.analysis(snippet, selection: .python, locale: "en")
        XCTAssertEqual(report.structure.count, 6)
        XCTAssertEqual(report.syntaxNotes.count, 1)
        XCTAssertTrue(report.syntaxNotes[0].hasPrefix("4:"))
        let valid = try NativeCodeIntelligence.analysis("if i == 3:\n    break\nwhile (n := 2):\n    break\n# if i = 3:", selection: .python, locale: "en")
        XCTAssertTrue(valid.syntaxNotes.isEmpty)
        let other = try NativeCodeIntelligence.analysis(snippet, selection: .javascript, locale: "en")
        XCTAssertTrue(other.structure.isEmpty)
        XCTAssertTrue(other.syntaxNotes.isEmpty)
    }

    func testGlossaryExplainsOnlyTermsPresent() {
        let glossary = NativeCodeIntelligence.learningGlossary("PWA and OAuth", locale: "en") ?? ""
        XCTAssertTrue(glossary.contains("PWA:"))
        XCTAssertTrue(glossary.contains("OAuth:"))
        XCTAssertFalse(glossary.contains("IAM:"))
        XCTAssertNil(NativeCodeIntelligence.learningGlossary("basic task", locale: "fr"))
    }

    func testUnknownAndMixedRemainUnverifiedAndInputIsBounded() throws {
        XCTAssertNil(try NativeCodeIntelligence.analysis("nonsense", selection: .auto, locale: "en").language)
        XCTAssertNil(try NativeCodeIntelligence.analysis("print(1)\nconst n=2", selection: .auto, locale: "en").language)
        XCTAssertThrowsError(try NativeCodeIntelligence.analysis(" ", selection: .auto, locale: "fr"))
        XCTAssertThrowsError(try NativeCodeIntelligence.analysis(String(repeating: "a", count: 20_001), selection: .auto, locale: "fr"))
        XCTAssertThrowsError(try NativeCodeIntelligence.analysis(String(repeating: "a\n", count: 700), selection: .auto, locale: "fr"))
    }
}
