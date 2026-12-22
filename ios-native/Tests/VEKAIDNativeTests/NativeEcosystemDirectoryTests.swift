import XCTest
@testable import VEKAIDNative
import VEKAIDInternalResources

final class NativeEcosystemDirectoryTests: XCTestCase {
    // The owner-space data is linked by the internal app only; these tests play that app.
    override func setUp() {
        super.setUp()
        NativeInternalResources.install(VEKAIDInternalResources.url)
    }

    func testReadsThePinnedInventoryAndFiltersWithoutDroppingSourceRows() throws {
        let catalog = try NativeEcosystemCatalog.local()
        let all = catalog.directory(matching: "", filter: .all)
        XCTAssertEqual(all.folders.map(\.name), catalog.folders.map(\.name))
        XCTAssertEqual(all.files.map(\.id), catalog.files.map(\.id))
        XCTAssertEqual(all.folders.count, 17)
        XCTAssertEqual(all.files.count, 16)

        let folders = catalog.directory(matching: "  UNREAL-VIDEO-STUDIO  ", filter: .folders)
        XCTAssertEqual(folders.folders.map(\.name), ["unreal-video-studio"])
        XCTAssertTrue(folders.files.isEmpty)
        let files = catalog.directory(matching: "CORE.md", filter: .files)
        XCTAssertEqual(files.files.map(\.path), ["vekaid-runtime/CORE.md"])
        XCTAssertTrue(files.folders.isEmpty)
    }

    func testArchivedBranchCanBeSearchedAndUnknownQueriesStayEmpty() throws {
        let catalog = try NativeEcosystemCatalog.local()
        let branch = "claude/pensive-tesla-toj4jk"
        let entries = catalog.directory(matching: branch, filter: .all)
        XCTAssertEqual(entries.folders.map(\.name), ["coordination"])
        XCTAssertFalse(entries.files.isEmpty)
        XCTAssertTrue(entries.files.allSatisfy { $0.branch == branch })
        XCTAssertEqual(NativeEcosystemCatalog.referenceBranch(forFolder: "agent-registry"), "main")
        let empty = catalog.directory(matching: "nonexistent-inventory-entry", filter: .all)
        XCTAssertTrue(empty.folders.isEmpty && empty.files.isEmpty)
    }
}
