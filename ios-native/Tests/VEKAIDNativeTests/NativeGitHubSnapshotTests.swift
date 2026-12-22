import XCTest
@testable import VEKAIDNative

final class NativeGitHubSnapshotTests: XCTestCase {
    private func data(_ rows: String, date: String = "2026-12-03T03:00:00.123Z", scope: String = "Vekaid-T-Engine/Private Workspace") -> Data {
        Data("""
        {"schema":"vekaid.github-snapshot.v1","repository":"\(scope)","observed_at":"\(date)","pull_requests":[\(rows)]}
        """.utf8)
    }

    func testRealV23SnapshotAndFixedRepositoryLink() throws {
        let s = try NativeGitHubSnapshot.decode(data(#"{"number":"42","title":"<b>test</b>","status":"open","url":"https://example.test/"}"#))
        XCTAssertEqual(s.pullRequests[0].title, "<b>test</b>")
        XCTAssertEqual(s.pullRequests[0].url.absoluteString, "https://github.com/Vekaid-T-Engine/Vekaid-AI-Ecosystem/pull/42")
        XCTAssertNotNil(s.observationDate)
    }

    func testRejectsWrongScopeDatesDuplicatePayloadsAndIdentityInjection() {
        let row = #"{"number":42,"title":"Native","status":"open"}"#
        for item in [data(row, date: "n/a"), data(row, scope: "Other/Project"),
                     data(row + "," + row), data(#"{"number":"42/../../x"}"#), data(#"{"number":0}"#)] {
            XCTAssertThrowsError(try NativeGitHubSnapshot.decode(item))
        }
    }

    func testBoundsAndEscaping() {
        let rows = (1...81).map { "{\"number\":\($0)}" }.joined(separator: ",")
        XCTAssertThrowsError(try NativeGitHubSnapshot.decode(data(rows)))
        XCTAssertThrowsError(try NativeGitHubSnapshot.decode(Data(repeating: 0x20, count: NativeGitHubSnapshot.maxBytes + 1)))
        XCTAssertThrowsError(try NativeGitHubSnapshot.decode(data(#"{"number":23,"title":"origin\u202eevil"}"#)))
    }

    func testReadingFileDoesNotChangeSource() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let fixture = data(#"{"number":9}"#)
        try fixture.write(to: path)
        defer { try? FileManager.default.removeItem(at: path) }
        XCTAssertEqual(try NativeGitHubSnapshot.read(from: path).pullRequests.first?.number, 9)
        XCTAssertEqual(try Data(contentsOf: path), fixture)
    }
}

extension NativeGitHubSnapshotTests {
    func testSnapshotCopyIsCompleteAndDoesNotImplySync() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeGitHubSnapshotCopy.isComplete(locale), locale)
            for key in NativeGitHubSnapshotCopy.Key.allCases {
                let text = NativeGitHubSnapshotCopy.text(key, locale)
                XCTAssertFalse(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if locale != "en" {
                    XCTAssertNotEqual(text, NativeGitHubSnapshotCopy.text(key, "en"), locale)
                }
            }
        }
        let notice = NativeGitHubSnapshotCopy.text(.localOnly, "zh-Hans")
        XCTAssertTrue(notice.contains("仅保存在本机"))
        XCTAssertTrue(notice.contains("不会同步"))
    }
}
