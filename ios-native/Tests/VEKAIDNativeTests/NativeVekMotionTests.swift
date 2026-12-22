import XCTest
@testable import VEKAIDNative

final class NativeVekMotionTests: XCTestCase {
    func testReducedAndInactiveMotionHaveARestingPose() {
        for t in [0, 1.6, 2.385, 6.4, 17.2, Double.infinity] {
            XCTAssertEqual(NativeVekMotion.sample(at: t, animated: false), .resting)
        }
        XCTAssertEqual(NativeVekMotion.sample(at: .nan, animated: true), .resting)
        XCTAssertEqual(NativeVekMotion.sample(at: -1, animated: true), .resting)
    }

    func testWebFloatBlinkWaveAndGlowAreBounded() {
        let float = NativeVekMotion.sample(at: 1.6, animated: true)
        XCTAssertEqual(float.lift, -5, accuracy: 0.0001)
        XCTAssertEqual(float.glow, 1, accuracy: 0.0001)
        XCTAssertEqual(float.shadow, 0.8, accuracy: 0.0001)
        XCTAssertEqual(NativeVekMotion.sample(at: 2.385, animated: true).eyeScale, 0.08, accuracy: 0.0001)
        XCTAssertEqual(NativeVekMotion.sample(at: 6.56, animated: true).waveDegrees, -25, accuracy: 0.0001)
        XCTAssertEqual(NativeVekMotion.sample(at: 8, animated: true).waveDegrees, 0, accuracy: 0.0001)
    }
}
