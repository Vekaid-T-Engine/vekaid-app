import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeManualAvailabilityTests: XCTestCase {
    private enum Change { case none, duplicate, badLocal, badStatus, missingDate }
    private func export(_ change: Change = .none) throws -> Data {
        var rows: [[String: Any]] = ["codex", "chatgpt", "claude-code", "claude-chat", "deepseek-chat", "deepseek-api", "ollama"].map {
            ["id": $0, "state": "unknown", "reset": "", "note": "", "observed_at": NSNull()]
        }
        rows[0] = ["id": "codex", "state": "cooldown", "reset": "2026-12-01T21:15", "note": "Déclaré",
                   "observed_at": "2026-12-03T11:39:20.197Z"]
        switch change {
        case .none: break
        case .duplicate: rows[1] = rows[0]
        case .badLocal: rows[0]["reset"] = "2026-02-30T00:00"
        case .badStatus: rows[0]["state"] = "running"
        case .missingDate: rows[0]["observed_at"] = NSNull()
        }
        return try JSONSerialization.data(withJSONObject: [
            "schema": "vekaid.cooldowns.manual.v1", "exported_at": "2026-12-03T12:09:25.123Z", "observations": rows
        ])
    }

    func testExactWebExportKeepsUnknownAndExpiredCooldownDistinct() throws {
        let report = try NativeManualAvailability.decode(export())
        XCTAssertEqual(report.observations.count, 7)
        XCTAssertEqual(report.observations[0].state, .cooldown)
        XCTAssertEqual(report.observations[0].resetLocal, "2026-12-01T21:15")
        XCTAssertEqual(report.observations[1].state, .unknown)
        XCTAssertNil(report.observations[1].observedAt)
    }

    func testDuplicateMalformedAndUndatedReportedStatesRejected() throws {
        for change in [Change.duplicate, .badLocal, .badStatus, .missingDate] {
            XCTAssertThrowsError(try NativeManualAvailability.decode(export(change)))
        }
    }

    func testEqualOrOlderExportCannotOverwriteDisplayedReport() throws {
        let data = try export()
        let date = try NativeManualAvailability.decode(data).exportedAt
        XCTAssertThrowsError(try NativeManualAvailability.decode(data, previous: date))
        XCTAssertThrowsError(try NativeManualAvailability.decode(data, previous: date.addingTimeInterval(60)))
        XCTAssertNoThrow(try NativeManualAvailability.decode(data, previous: date.addingTimeInterval(-60)))
    }
    func testStoredReportSurvivesFreshSessionAndRefusesStaleWrites() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let path = directory.appendingPathComponent("observations.json")
        let store = NativeManualAvailabilityStore(path: path)
        XCTAssertNil(try store.read())
        let value = try NativeManualAvailability.decode(export())
        XCTAssertThrowsError(try store.apply(value, now: value.exportedAt.addingTimeInterval(-360)))
        XCTAssertNil(try store.read())
        try store.apply(value, now: value.exportedAt)
        let first = try Data(contentsOf: path)
        let reopened = NativeManualAvailabilityStore(path: path)
        XCTAssertEqual(try reopened.read(), value)
        XCTAssertThrowsError(try reopened.apply(value, now: value.exportedAt))
        XCTAssertEqual(try Data(contentsOf: path), first)
        try reopened.clear()
        XCTAssertNil(try reopened.read())
    }

}
