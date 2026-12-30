import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeEvidenceEnvelopeTests: XCTestCase {
    func testRoundTripAndWrongRecoveryKey() throws {
        let key = NativeEvidenceEnvelope.generate()
        let bytes = Data("private evidence".utf8)
        let sealed = try NativeEvidenceEnvelope.seal(bytes, code: key)
        XCTAssertEqual(try NativeEvidenceEnvelope.open(sealed, code: key), bytes)
        XCTAssertThrowsError(try NativeEvidenceEnvelope.open(sealed, code: NativeEvidenceEnvelope.generate()))
        XCTAssertThrowsError(try NativeEvidenceEnvelope.open(bytes, code: key))
    }

    func testMissionRestoreRequiresMissionScope() throws {
        let code = NativeEvidenceEnvelope.generate()
        let data = try NativeMissionBackup.encode([])
        let file = try NativeEvidenceEnvelope.seal(data, code: code, scope: .missions)
        XCTAssertThrowsError(try NativeEvidenceEnvelope.open(file, code: code, scope: .evidence))
        let clear = try NativeEvidenceEnvelope.open(file, code: code, scope: .missions)
        let plan = try NativeMissionBackup.plan(clear, current: [])
        XCTAssertTrue(plan.additions.isEmpty)
    }

    func testWorkspaceRestoresWithoutAddingDuplicates() throws {
        var original = NativeWorkspace.Snapshot()
        original[.notes] = [.init(id: "note-1", date: "2026-12-30", title: "Lab", body: "Notes")]
        let key = NativeEvidenceEnvelope.generate()
        let data = try NativeWorkspace.encode(original)
        let file = try NativeEvidenceEnvelope.seal(data, code: key, scope: .workspace)
        let bytes = try NativeEvidenceEnvelope.open(file, code: key, scope: .workspace)
        let restored = try NativeWorkspace.decode(bytes)
        XCTAssertEqual(original, restored)
        XCTAssertEqual(try NativeWorkspace.merge(local: original, incoming: restored).added, 0)
        XCTAssertThrowsError(try NativeEvidenceEnvelope.open(file, code: key, scope: .missions))
    }

    func testRejectsMalformedKeyAndEmptyInput() {
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(Data([1]), code: "invalid"))
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(Data(), code: NativeEvidenceEnvelope.generate()))
    }

    func testEnvelopeAppliesSizeLimitsBeforeReadingAndAfterWriting() {
        let key = NativeEvidenceEnvelope.generate()
        let oversized = Data(repeating: 0x20, count: AcademyWebImport.maxBytes + 1)
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(oversized, code: key))
        XCTAssertThrowsError(try NativeEvidenceEnvelope.open(oversized, code: key))
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(oversized, code: key, scope: .workspace))
    }
}
