import XCTest
@testable import VEKAIDNative

final class NativeLaunchMotionTests: XCTestCase {
    func testColdLaunchPhasesSettleBeforeDismissal() {
        let start = motion(0)
        XCTAssertEqual(start.markReveal, 0)
        XCTAssertEqual(start.markScale, 0.94, accuracy: 0.001)
        XCTAssertEqual(start.brandOpacity, 0)
        XCTAssertEqual(start.sweepOpacity, 0)
        XCTAssertEqual(start.ring(delay: 0.19).opacity, 0)

        let middle = motion(0.54)
        XCTAssertEqual(middle.markScale, 1.02, accuracy: 0.001)
        XCTAssertGreaterThan(middle.markReveal, 0)
        XCTAssertLessThan(middle.markReveal, 1)
        XCTAssertGreaterThan(middle.ring(delay: 0.19).opacity, 0.25)
        XCTAssertGreaterThan(middle.ring(delay: 0.19).scale, 1)
        XCTAssertGreaterThan(middle.sweepOpacity, 0.45)
        XCTAssertGreaterThan(middle.haloOpacity, 0.1)
        XCTAssertLessThan(middle.brandOpacity, 0.25)

        let end = motion(Double(NativeLaunchMotion.durationMS) / 1000)
        XCTAssertEqual(end.markReveal, 1)
        XCTAssertEqual(end.markScale, 1, accuracy: 0.001)
        XCTAssertEqual(end.brandOpacity, 1)
        XCTAssertEqual(end.brandOffset, 0)
        XCTAssertEqual(end.sweepOpacity, 0)
        XCTAssertEqual(end.ring(delay: 0.32).opacity, 0)
    }

    func testReducedMotionAndBackgroundHaveNoMovingEffects() {
        for sample in [
            NativeLaunchMotion(seconds: 0.54, reduceMotion: true, active: true),
            NativeLaunchMotion(seconds: 0.54, reduceMotion: false, active: false)
        ] {
            XCTAssertEqual(sample.markReveal, 1)
            XCTAssertEqual(sample.markScale, 1)
            XCTAssertEqual(sample.brandOpacity, 1)
            XCTAssertEqual(sample.ring(delay: 0.19).opacity, 0)
            XCTAssertEqual(sample.sweepOpacity, 0)
            XCTAssertEqual(sample.haloOpacity, 0)
        }
    }

    func testInvalidClockSamplesNeverProduceInvalidGeometry() {
        for invalid in [Double.nan, -.infinity, -1.0, .infinity] {
            XCTAssertEqual(motion(invalid).markScale, motion(0).markScale)
        }
    }

    func testForegroundReplayRespectsHistoricalDelayAndReducedMotion() {
        XCTAssertFalse(NativeLaunchMotion.shouldReplay(afterBackground: 1.5, reduceMotion: false))
        XCTAssertTrue(NativeLaunchMotion.shouldReplay(afterBackground: 1.51, reduceMotion: false))
        XCTAssertFalse(NativeLaunchMotion.shouldReplay(afterBackground: 3, reduceMotion: true))
        XCTAssertFalse(NativeLaunchMotion.shouldReplay(afterBackground: .infinity, reduceMotion: false))
    }

    private func motion(_ seconds: Double) -> NativeLaunchMotion {
        NativeLaunchMotion(seconds: seconds, reduceMotion: false, active: true)
    }
}
