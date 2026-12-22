import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeLegacyWorkshopTests: XCTestCase {
    private let review = NativeLegacyWorkshop.Review(code: "let x = 1", explanation: "Declares a constant.")
    private let row = NativeLegacyWorkshop.Entry(text: "Local work and evidence", date: "2026-11-24T12:00:00.000Z")

    private func export(_ historical: NativeLegacyWorkshop.State?,
                        version: String = "23.50.1") throws -> Data {
        let wire: Any = try historical.map { String(decoding: try JSONEncoder().encode($0), as: UTF8.self) as Any } ?? NSNull()
        return try JSONSerialization.data(withJSONObject: [
            "format": "vekaid.backup.v23", "version": version, "schemaVersion": 2,
            "tickets": [["id": "unrelated"]],
            "legacy": ["atlas": NSNull(), "commanddeck": NSNull(), "intel": wire]
        ])
    }

    func testRealNestedExportFormatKeepsAnswersAndDeduplicatesOnReimport() throws {
        let onDevice = NativeLegacyWorkshop.State(answers: ["0": 0], notes: [review])
        let web = NativeLegacyWorkshop.State(answers: ["0": 1, "1": 1], notes: [review], flow: [row], proof: [row])
        let backup = try export(web)
        let plan = try NativeLegacyWorkshop.plan(backup, current: onDevice)
        XCTAssertEqual(plan.result.answers, ["0": 0, "1": 1])
        XCTAssertEqual(plan.result.notes, [review])
        XCTAssertEqual(plan.result.flow, [row])
        XCTAssertEqual(plan.result.proof, [row])
        XCTAssertEqual(plan.added, 3)
        XCTAssertEqual(plan.kept, 2)
        XCTAssertEqual(NativeLegacyWorkshop.correctAnswers(plan.result), 2)
        XCTAssertEqual(try NativeLegacyWorkshop.plan(backup, current: plan.result).added, 0)
    }

    func testBadVersionAbsentWorkshopAndInvalidDatesNeverMakeAPlan() throws {
        XCTAssertThrowsError(try NativeLegacyWorkshop.plan(export(.init(), version: "23.49.0"), current: .init()))
        XCTAssertThrowsError(try NativeLegacyWorkshop.plan(export(nil), current: .init()))
        XCTAssertThrowsError(try NativeLegacyWorkshop.plan(export(.init(answers: ["4": 0])), current: .init()))
        XCTAssertThrowsError(try NativeLegacyWorkshop.plan(export(.init(flow: [.init(text: "private", date: "corrupt")])), current: .init()))
        XCTAssertThrowsError(try NativeLegacyWorkshop.encoded(.init(notes: Array(repeating: review, count: NativeLegacyWorkshop.maxEntries + 1))))
    }

    func testStoreSavesPrivatelyAndRefusesStaleImportWithoutOverwriting() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let storage = NativeLegacyWorkshopStore(path: folder.appendingPathComponent("workshop.json"))
        let initial = try storage.load()
        let plan = try NativeLegacyWorkshop.plan(export(.init(notes: [review])), current: initial)
        let intervening = NativeLegacyWorkshop.State(flow: [row])
        try storage.save(intervening, replacing: initial)
        XCTAssertThrowsError(try storage.save(plan.result, replacing: plan.baseline))
        XCTAssertEqual(try storage.load(), intervening)
    }
}

extension NativeLegacyWorkshopTests {
    func testNativeExportIsScopedAndCanBeReimportedWithoutOverwriting() throws {
        let workshop = NativeLegacyWorkshop.State(answers: ["2": 2], notes: [review], flow: [row])
        let bytes = try NativeLegacyWorkshop.export(workshop)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["format", "schemaVersion", "workshop"])
        let restored = try NativeLegacyWorkshop.plan(bytes, current: .init())
        XCTAssertEqual(restored.result, workshop)
        XCTAssertEqual(try NativeLegacyWorkshop.plan(bytes, current: workshop).added, 0)
    }
}
