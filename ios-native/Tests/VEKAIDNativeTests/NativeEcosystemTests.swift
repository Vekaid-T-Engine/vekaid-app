import XCTest
@testable import VEKAIDNative

final class NativeEcosystemTests: XCTestCase {
    func testEcosystemNavigationUsesAllSixteenShellLanguages() {
        for identifier in NativeShellLocale.supported {
            XCTAssertTrue(NativeEcosystemCopy.isComplete(identifier), identifier)
        }
        XCTAssertEqual(NativeEcosystemCopy.text(.title, "zh-Hans"), "生态系统")
        XCTAssertEqual(NativeEcosystemCopy.text(.projects, "ar"), "المشاريع")
        XCTAssertNotEqual(NativeEcosystemCopy.text(.source, "fr"), NativeEcosystemCopy.text(.source, "en"))
    }

    func testRealPublicPlaybookIsPackagedWithoutPrivateWorkflow() throws {
        let c = try NativePublicPlaybook.local()
        XCTAssertEqual(c.version, "1.2")
        XCTAssertEqual(c.chapters.count, 21)
        XCTAssertTrue(c.scope.contains("sans données privées"))
    }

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
