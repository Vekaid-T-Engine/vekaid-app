import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeGuardianParityTests: XCTestCase {
    func testWebAndNativeLabelsCoverAllSixteenLocales() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeGuardianCopy.complete(locale), locale)
            for entry in NativeGuardianCopy.Key.allCases {
                XCTAssertFalse(NativeGuardianCopy.text(entry, locale).isEmpty, locale)
            }
        }
        XCTAssertEqual(NativeGuardianCopy.text(.disclosure, "zh-Hans"),
                       "结果针对受测代码，并非 iPhone 的实时测量。")
        XCTAssertEqual(NativeGuardianCopy.text(.main, "ar"), "تدقيق الفرع الرئيسي")
        XCTAssertEqual(NativeGuardianCopy.text(.failed, "de"), "Fehlgeschlagen")
        XCTAssertEqual(NativeGuardianCopy.stateKey(.skipped), .skipped)
        XCTAssertEqual(NativeGuardianCopy.stateKey(.unknown), .unknown)
        let locale = Locale(identifier: "ar")
        XCTAssertFalse(Date(timeIntervalSince1970: 3600).formatted(
            Date.FormatStyle(date: .abbreviated, time: .shortened, locale: locale)
        ).isEmpty)
    }

    private func export(_ body: String, overrides: [String: String] = [:]) throws -> Data {
        var fields = ["format": "vekaid.local-analysis.v1", "provider": "ollama",
                      "model": "qwen3.5:4b", "mode": "guardian", "status": "unreviewed", "body": body]
        for (key, value) in overrides { fields[key] = value }
        return try JSONSerialization.data(withJSONObject: fields)
    }

    func testLocalFileImportReturnsOnlyVerbatimBody() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("review-only.json")
        let body = "Première ligne\n**Pas de formatage** <b>这是内容</b>\nالسطر الثالث"
        let bytes = try export(body, overrides: ["title": "test report"])
        try bytes.write(to: url)
        XCTAssertEqual(try GuardianLocalAnalysis.read(url), body)
        XCTAssertEqual(try Data(contentsOf: url), bytes)
        XCTAssertThrowsError(try GuardianLocalAnalysis.read(directory))
        try Data(repeating: 0x20, count: GuardianLocalAnalysis.maxBytes + 1).write(to: url)
        XCTAssertThrowsError(try GuardianLocalAnalysis.read(url))
    }

    func testLocalFileRejectsUnsupportedProducerStatusAndOversizeUTF16() throws {
        let invalid = ["format":"vekaid.local-analysis.v2","provider":"hosted","model":"different",
                       "mode":"studio","status":"approved-by-interface"]
        for (key, value) in invalid {
            XCTAssertThrowsError(try GuardianLocalAnalysis.decode(export("text", overrides: [key:value])), key)
        }
        XCTAssertThrowsError(try GuardianLocalAnalysis.decode(export(" \n\t ")))
        XCTAssertThrowsError(try GuardianLocalAnalysis.decode(export(String(repeating: "🍞", count: 6001))))
        XCTAssertNoThrow(try GuardianLocalAnalysis.decode(export(String(repeating: "🍞", count: 6000))))
        XCTAssertThrowsError(try GuardianLocalAnalysis.decode(Data(repeating: 0x20, count: 100001)))
    }
}
