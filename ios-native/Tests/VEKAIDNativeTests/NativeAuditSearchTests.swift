import XCTest
@testable import VEKAIDNative

final class NativeAuditSearchTests: XCTestCase {
    func testTermsMustBelongToSameAudit() {
        let first = NativeWorkspace.Entry(id: "1", date: "2026-12-30", title: "Réseau", body: "Bureau Lyon")
        let second = NativeWorkspace.Entry(id: "2", date: "2026-12-29", title: "Stockage", body: "Bureau Lyon")
        let entries = [first, second]
        XCTAssertEqual(NativeAuditSearch.matching(entries, query: "  "), entries)
        XCTAssertEqual(NativeAuditSearch.matching(entries, query: "réseau LYON 12-30"), [first])
        XCTAssertTrue(NativeAuditSearch.matching(entries, query: "stockage 12-30").isEmpty)
    }
}
