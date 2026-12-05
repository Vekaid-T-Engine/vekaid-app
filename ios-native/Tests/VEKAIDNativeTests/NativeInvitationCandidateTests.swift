import XCTest
@testable import VEKAIDNative

final class NativeInvitationCandidateTests: XCTestCase {
    let code = String(repeating: "a", count: 43)

    var valid: String {
        "https://vekaid-t-engine.github.io/vekaid-app/#pair=\(code)&pc=https%3A%2F%2Fpc.example.ts.net"
    }

    func testPrefillOnlyReturnsTheExactValidInvitation() {
        XCTAssertEqual(NativeInvitationCandidate.accepted(valid), valid)
        XCTAssertEqual(NativeInvitationCandidate.accepted(" \n\(valid) "), " \n\(valid) ")
        XCTAssertNil(NativeInvitationCandidate.accepted(nil))
        XCTAssertNil(NativeInvitationCandidate.accepted(""))
        XCTAssertNil(NativeInvitationCandidate.accepted(valid + String(repeating: " ", count: 4_096)))
    }

    func testCameraAndPhotoCandidateCannotBypassInvitationValidation() {
        for raw in [
            valid.replacingOccurrences(of: "https://vekaid-t-engine", with: "http://vekaid-t-engine"),
            valid.replacingOccurrences(of: "vekaid-t-engine.github.io", with: "vekaid-other.github.io"),
            valid.replacingOccurrences(of: "pc.example.ts.net", with: "pc.example.com"),
            valid + "%3A443", valid + "%2Fother", valid + "%3Fother",
            valid + "&pair=" + code,
        ] {
            XCTAssertNil(NativeInvitationCandidate.accepted(raw))
        }
    }
}
