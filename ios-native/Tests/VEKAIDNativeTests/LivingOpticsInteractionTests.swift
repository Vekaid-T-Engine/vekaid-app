import Foundation
import XCTest
@testable import VEKAIDNative

final class LivingOpticsInteractionTests: XCTestCase {
    func testFractionalDragInterpolatesUntilRelease() {
        let optics = LivingOpticsSpring()
        optics.select(.fan, moving: false)
        let time = ProcessInfo.processInfo.systemUptime
        let from = optics.sample(form: .stack, time: time, moving: false, shared: true)
        let to = optics.sample(form: .ascent, time: time, moving: false, shared: true)
        optics.preview(position: 1.5)
        let middle = optics.sample(form: .fan, time: time, moving: true, shared: true)
        XCTAssertEqual(middle.count, 15)
        for i in middle.indices {
            XCTAssertEqual(middle[i].count, 96)
            for j in middle[i].indices {
                XCTAssertEqual(middle[i][j].x, (from[i][j].x + to[i][j].x) / 2, accuracy: 0.0001)
                XCTAssertEqual(middle[i][j].y, (from[i][j].y + to[i][j].y) / 2, accuracy: 0.0001)
            }
        }
        // Both tab hosts see the same pose, not two independent spring steps.
        XCTAssertEqual(middle, optics.sample(form: .orbit, time: time, moving: true, shared: true))
        optics.preview(position: 1)
        XCTAssertEqual(from, optics.sample(form: .fan, time: time, moving: true, shared: true))
    }

    func testDragCancellationSettlesToCommittedTabAndReduceMotionIsStatic() {
        let optics = LivingOpticsSpring()
        optics.select(.leaf, moving: false)
        optics.preview(position: 4)
        optics.endPreview()
        let after = ProcessInfo.processInfo.systemUptime + 1
        let committed = optics.sample(form: .leaf, time: after, moving: false, shared: true)
        XCTAssertEqual(committed, optics.sample(form: .fan, time: after, moving: true, shared: true))
        optics.preview(position: 0.4)
        XCTAssertEqual(committed, optics.sample(form: .leaf, time: after, moving: false, shared: true))
    }
}
