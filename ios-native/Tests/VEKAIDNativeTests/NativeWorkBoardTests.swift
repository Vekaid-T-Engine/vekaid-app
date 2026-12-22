import XCTest
@testable import VEKAIDNative
import VEKAIDInternalResources

final class NativeWorkBoardTests: XCTestCase {
    // The owner-space data is linked by the internal app only; these tests play that app.
    override func setUp() {
        super.setUp()
        NativeInternalResources.install(VEKAIDInternalResources.url)
    }

    func testRealWebSnapshotPreservesCountAndIdentity() throws {
        let board = try NativeWorkBoard.local()
        XCTAssertEqual(board.webCommit, "4ed08898fbc87f2257c5e3621ca41d09aff8dbe5")
        XCTAssertEqual(board.observed, "2026-11-24")
        XCTAssertEqual(board.entries.count, 47)
        XCTAssertEqual(board.groups.count, 10)
        XCTAssertEqual(board.filtered(query: " #62 ", group: "Interface", status: .open).map(\.id), [62])
        XCTAssertTrue(board.filtered(query: "#62", group: "Interface", status: .merged).isEmpty)
        XCTAssertEqual(board.filtered(query: "securite", group: "Sécurité", status: nil).count, 2)
        XCTAssertTrue(board.filtered(query: "nonexistent parité", group: nil, status: nil).isEmpty)
    }

    func testShellStringsPresentInAllLocales() {
        for locale in NativeShellLocale.supported {
            for key in NativeWorkBoardCopy.Key.allCases {
                XCTAssertFalse(NativeWorkBoardCopy.text(key, locale).isEmpty)
            }
            if locale != "en" {
                XCTAssertNotEqual(NativeWorkBoardCopy.text(.title, locale), NativeWorkBoardCopy.text(.title, "en"))
            }
        }
    }
}
