import XCTest
@testable import VEKAIDNative

final class NativeSectionMotionTests: XCTestCase {
    func testNativeEntranceStartsAndSettlesAtTheExpectedValues() {
        let first = NativeSectionMotion.sample(elapsed: 0, reduceMotion: false)
        XCTAssertEqual(first.opacity, 0.64, accuracy: 0.000_001)
        XCTAssertEqual(first.offsetY, 22)
        XCTAssertEqual(first.scale, 0.975, accuracy: 0.000_001)
        XCTAssertEqual(NativeSectionMotion.sample(elapsed: 0.34, reduceMotion: false), .resting)
        var previous = first
        for ms in 1...340 {
            let next = NativeSectionMotion.sample(elapsed: Double(ms) / 1_000, reduceMotion: false)
            XCTAssertGreaterThanOrEqual(next.opacity, previous.opacity)
            XCTAssertGreaterThanOrEqual(next.scale, previous.scale)
            XCTAssertLessThanOrEqual(next.offsetY, previous.offsetY)
            previous = next
        }
    }

    func testReducedMotionAndInvalidClockNeverAnimate() {
        for t in [0, 0.05, 0.2, -.infinity, .infinity, .nan] {
            XCTAssertEqual(NativeSectionMotion.sample(elapsed: t, reduceMotion: true), .resting)
        }
        XCTAssertEqual(NativeSectionMotion.sample(elapsed: .nan, reduceMotion: false), .resting)
        let contrast = NativeSectionMotion.sample(elapsed: 0, reduceMotion: false, increasedContrast: true)
        XCTAssertEqual(contrast.opacity, 1)
    }
}
