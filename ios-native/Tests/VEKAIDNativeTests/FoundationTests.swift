import XCTest
@testable import VEKAIDNative
final class FoundationTests: XCTestCase {
    func testInvitationValidation() throws {
        let code = String(repeating: "a", count: 43)
        let base = "https://vekaid-t-engine.github.io/vekaid-app/#pair=" + code
        XCTAssertEqual(try DeviceInvitation(base + "&pc=https%3A%2F%2Fpc.example.ts.net").host.host, "pc.example.ts.net")
        XCTAssertThrowsError(try DeviceInvitation(base + "&pc=https%3A%2F%2Fevil.example"))
        XCTAssertThrowsError(try DeviceInvitation(base + "&pc=https%3A%2F%2Fpc.example.ts.net%2Fother"))
        XCTAssertThrowsError(try DeviceInvitation(base + "&pc=https%3A%2F%2Fpc.example.ts.net&pair=" + code))
    }
    func testRootViewConstruction() { _ = RootView() }
}
