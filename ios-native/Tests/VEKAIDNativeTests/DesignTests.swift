import SwiftUI
import XCTest
@testable import VEKAIDNative

final class DesignTests: XCTestCase {
    func testCanonicalMarkRemainsSquareAndCenteredInWideBounds() {
        let bounds = VEKAIDMark().path(in: CGRect(x: 0, y: 0, width: 240, height: 160)).boundingRect
        XCTAssertEqual(bounds.minX, 74)
        XCTAssertEqual(bounds.minY, 34)
        XCTAssertEqual(bounds.maxX, 166)
        XCTAssertEqual(bounds.maxY, 128)
    }

    func testIdentityViewsConstructWithoutServices() {
        _ = VEKAIDAtmosphere()
        _ = VEKAIDOrbit(sweep: 0.6)
        _ = LaunchIdent()
        _ = VEKAIDPanel { Text(verbatim: "VEKAID") }
        _ = VEKAIDActionStyle(emphasis: .primary)
    }
}
