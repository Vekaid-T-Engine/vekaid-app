import XCTest
@testable import VEKAIDNative
import VEKAIDInternalResources

final class NativeEcosystemTests: XCTestCase {
    // The owner-space data is linked by the internal app only; these tests play that app.
    override func setUp() {
        super.setUp()
        NativeInternalResources.install(VEKAIDInternalResources.url)
    }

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
