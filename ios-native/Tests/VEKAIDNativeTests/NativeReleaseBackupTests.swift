import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeReleaseBackupTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_790_000_000)

    func testNativeBackupIncludesVersionAndRoundTripsOriginalCheckIdentifiers() throws {
        let entries = try NativeReleaseCheck.allCases.reduce([NativeReleaseEntry]()) { rows, check in
            try NativeReleaseChecklist.set(check, done: check == .security, entries: rows, now: now)
        }
        let bytes = try NativeReleaseChecklist.encodeBackup(entries)
        XCTAssertEqual(bytes, try NativeReleaseChecklist.encodeBackup(Array(entries.reversed())))
        let header = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        XCTAssertEqual(header["format"] as? String, "vekaid.release.native.v1")
        XCTAssertEqual(header["schemaVersion"] as? Int, 1)
        XCTAssertNil(header["version"])
        let preview = try NativeReleaseChecklist.planNative(bytes, local: [])
        XCTAssertEqual(preview.added, entries.sorted { $0.id.rawValue < $1.id.rawValue })
        XCTAssertEqual(preview.kept, 0)
        XCTAssertThrowsError(try NativeReleaseChecklist.plan(bytes, local: []))
    }

    func testCollisionsAndReplaysKeepAllLocalValuesAndStalePreviewsFail() throws {
        let remote = try NativeReleaseChecklist.set(.security, done: true, entries: [], now: now)
        let backup = try NativeReleaseChecklist.encodeBackup(NativeReleaseChecklist.set(.deploy, done: true, entries: remote, now: now))
        let current = try NativeReleaseChecklist.set(.security, done: false, entries: [], now: now.addingTimeInterval(10))
        let preview = try NativeReleaseChecklist.planNative(backup, local: current)
        XCTAssertEqual(preview.kept, 1)
        XCTAssertEqual(preview.added.map(\.id), [.deploy])
        let combined = try preview.apply(to: current)
        XCTAssertEqual(Array(combined.prefix(1)), current)
        let repeated = try NativeReleaseChecklist.planNative(backup, local: combined)
        XCTAssertTrue(repeated.added.isEmpty)
        XCTAssertEqual(repeated.kept, 2)
        XCTAssertEqual(try repeated.apply(to: combined), combined)
        let changed = try NativeReleaseChecklist.set(.robots, done: true, entries: current, now: now)
        XCTAssertThrowsError(try preview.apply(to: changed)) {
            XCTAssertEqual($0 as? NativeReleaseChecklist.Rejection, .stale)
        }
    }

    func testWrongFormatVersionBoundsAndDuplicateBackupNeverLoad() throws {
        let bytes = try NativeReleaseChecklist.encodeBackup([])
        let raw = try XCTUnwrap(String(data: bytes, encoding: .utf8))
        for changed in [
            raw.replacingOccurrences(of: "vekaid.release.native.v1", with: "vekaid.backup.v23"),
            raw.replacingOccurrences(of: "\"schemaVersion\":1", with: "\"schemaVersion\":2"),
            raw.replacingOccurrences(of: "\"schemaVersion\":1", with: "\"schemaVersion\":1,\"version\":\"23.50.1\"")
        ] {
            XCTAssertThrowsError(try NativeReleaseChecklist.planNative(Data(changed.utf8), local: []))
        }
        XCTAssertThrowsError(try NativeReleaseChecklist.planNative(Data(repeating: 0, count: 5_000_001), local: []))
        let one = try NativeReleaseChecklist.set(.security, done: true, entries: [], now: now)
        XCTAssertThrowsError(try NativeReleaseChecklist.encodeBackup(one + one))
    }
}

extension NativeReleaseBackupTests {
    func testNativeBackupActionsKeepExplicitLocalizedImportAndExport() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(NativeReleaseBackupCopy.supportedLocales, locales)
        let english = NativeShellLocale.resolve("en", systemIdentifier: "en_US")
        for code in locales {
            let language = NativeShellLocale.resolve(code, systemIdentifier: "en_US")
            let copy = NativeReleaseBackupCopy.Key.allCases.map { NativeReleaseBackupCopy.text($0, language) }
            XCTAssertEqual(Set(copy).count, 4)
            XCTAssertTrue(copy.allSatisfy { !$0.isEmpty }, code)
            if code != "en" {
                for key in NativeReleaseBackupCopy.Key.allCases {
                    XCTAssertNotEqual(NativeReleaseBackupCopy.text(key, language),
                                      NativeReleaseBackupCopy.text(key, english), code)
                }
            }
        }
        let french = NativeShellLocale.resolve("fr", systemIdentifier: "fr_FR")
        XCTAssertTrue(NativeReleaseBackupCopy.text(.exportFailed, french).contains("reste inchangée"))
    }
}
