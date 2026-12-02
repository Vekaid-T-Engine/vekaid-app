import XCTest
@testable import VEKAIDNative
final class NativePairingTests: XCTestCase {
    func testInvitationValidation() {
        let code = String(repeating: "a", count: 43)
        let base = "https://vekaid-t-engine.github.io/vekaid-app/#pair=" + code + "&pc="
        XCTAssertNotNil(NativeInvitation(base + "https%3A%2F%2Fpc.example.ts.net"))
        XCTAssertNil(NativeInvitation(base + "http%3A%2F%2Fpc.example.ts.net"))
        XCTAssertNil(NativeInvitation(base + "https%3A%2F%2Fexample.com"))
        XCTAssertNil(NativeInvitation(base + "https%3A%2F%2Fpc.example.ts.net%2Fsecret"))
        XCTAssertNil(NativeInvitation(base + "https%3A%2F%2Fpc.example.ts.net&pair=" + code))
    }
    func testSnapshotDecode() throws {
        let data = Data(#"{"format":"vekaid.live.v1","observed_at":"2026-12-02T03:51:55.439+00:00","providers":[{"id":"ollama","state":"available"}],"hardware":{"cpu_percent":5}}"#.utf8)
        let report = try JSONDecoder().decode(NativeSnapshot.self, from: data)
        XCTAssertNotNil(report.observed)
        XCTAssertEqual(report.hardware["cpu_percent"], 5)
        XCTAssertEqual(report.providers.first?.id, "ollama")
    }
}
