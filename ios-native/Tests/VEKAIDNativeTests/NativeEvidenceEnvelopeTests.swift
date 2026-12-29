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

    func testRejectsMalformedKeyAndEmptyInput() {
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(Data([1]), code: "invalid"))
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(Data(), code: NativeEvidenceEnvelope.generate()))
    }
}
