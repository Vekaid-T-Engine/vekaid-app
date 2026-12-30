import XCTest
@testable import VEKAIDNative

final class NativeAliasUpdateTests: XCTestCase {
    func testClearingAndReenteringNamePreservesGoal() throws {
        let original = try NativeLocalProfile.make(alias: "Alex", focus: "Réseaux")
        let cleared = try NativeLocalProfile.updatingAlias("  ", in: JSONEncoder().encode(original))
        let decoded = try NativeLocalProfile.decode(cleared)
        XCTAssertEqual(decoded.alias, "")
        XCTAssertEqual(decoded.focus, original.focus)
        let renamed = try NativeLocalProfile.updatingAlias("Sam", in: cleared)
        XCTAssertEqual(try NativeLocalProfile.decode(renamed).focus, original.focus)
    }

    func testEmptyAndCorruptProfilesAreDistinct() throws {
        let named = try NativeLocalProfile.updatingAlias("Alex", in: Data())
        XCTAssertTrue(try NativeLocalProfile.updatingAlias("", in: named).isEmpty)
        XCTAssertThrowsError(try NativeLocalProfile.updatingAlias("", in: Data([255])))
    }
}
