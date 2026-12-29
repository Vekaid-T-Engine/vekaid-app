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

    func testRejectsMalformedKeyAndEmptyInput() {
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(Data([1]), code: "invalid"))
        XCTAssertThrowsError(try NativeEvidenceEnvelope.seal(Data(), code: NativeEvidenceEnvelope.generate()))
    }
}
