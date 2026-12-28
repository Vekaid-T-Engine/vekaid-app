import XCTest
@testable import VEKAIDNative

final class NativeVekMotionTests: XCTestCase {
    func testReducedAndInactiveMotionHaveARestingPose() {
        for mood in NativeVekMotion.Mood.allCases {
            for t in [0, 0.6, 1.6, 17, Double.infinity] {
                XCTAssertEqual(NativeVekMotion.sample(at: t, animated: false, mood: mood), .resting)
            }
            for t in [0, -1, .nan, .infinity, NativeVekMotion.duration] {
                XCTAssertEqual(NativeVekMotion.sample(at: t, animated: true, mood: mood), .resting)
            }
        }
    }

    func testEachGestureAndItsSilhouetteFitTheCanvas() {
        var gestures = [[NativeVekMotion]]()
        for mood in NativeVekMotion.Mood.allCases {
            let poses = (0...78).map { NativeVekMotion.sample(at: Double($0)/30, animated: true, mood: mood) }
            XCTAssertFalse(gestures.contains(poses))
            gestures.append(poses)
            for pose in poses {
                for plate in NativeVekArt(pose).plates {
                    let points = [plate.start] + plate.curves.map(\.end)
                    XCTAssertTrue(points.allSatisfy { (0...200).contains($0.x) && (0...200).contains($0.y) })
                }
            }
        }
    }
}
