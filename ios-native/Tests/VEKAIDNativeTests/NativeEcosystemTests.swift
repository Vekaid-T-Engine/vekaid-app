import XCTest
@testable import VEKAIDNative

final class NativeEcosystemTests: XCTestCase {
    func testRealPublicWebSnapshotIsPackaged() throws {
        let c = try NativeEcosystemCatalog.local()
        XCTAssertEqual(c.projects.count, 12)
        XCTAssertEqual(c.roles.count, 19)
        XCTAssertEqual(c.folders.count, 17)
        XCTAssertEqual(c.files.count, 16)
        XCTAssertEqual(c.main_sha.count, 40)
        XCTAssertTrue(c.projects.contains { $0.id == "unreal" })
    }
}
