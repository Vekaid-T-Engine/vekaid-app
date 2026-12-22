import XCTest
@testable import VEKAIDNative

final class NativeLocalProfileTests: XCTestCase {
    func testUnicodeProfilePersistsLiteralsAndTrimsWhitespace() throws {
        let p = try NativeLocalProfile.make(alias: "  هدى  ", focus: "الدعم التقني")
        XCTAssertEqual(p.alias, "هدى")
        XCTAssertEqual(try NativeLocalProfile.decode(JSONEncoder().encode(p)), p)
    }
    func testBadAliasVersionAndSizeRejected() {
        XCTAssertThrowsError(try NativeLocalProfile.make(alias: " ", focus: ""))
        XCTAssertThrowsError(try NativeLocalProfile.make(alias: "x", focus: String(repeating: "a", count: 121)))
        XCTAssertThrowsError(try NativeLocalProfile.decode(Data(#"{"version":2,"alias":"x","focus":""}"#.utf8)))
        XCTAssertThrowsError(try NativeLocalProfile.decode(Data(repeating: 0, count: 4097)))
    }
}
