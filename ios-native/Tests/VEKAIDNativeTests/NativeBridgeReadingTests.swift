import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeBridgeReadingTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_796_371_200)
    private func response(hour: String = "16", state: String = "process-present") -> Data {
        // Canonical output from tools/live_bridge.py: numeric metrics already
        // normalized and explicit provider observations, never a user credential.
        Data("""
        {"format":"vekaid.live.v1","observed_at":"2026-12-03T\(hour):00:00.123456+00:00",
         "providers":[{"id":"codex","state":"\(state)","used_percent":null,"reset_at":null},
                      {"id":"claude","state":"limited","used_percent":82,"reset_at":"2026-12-03T17:00:00+00:00"}],
         "hardware":{"cpu_percent":27,"gpu_temperature_c":54.5,"vram_percent":25,"storage_percent":75}}
        """.utf8)
    }

    func testRealBridgeWireFormatKeepsExplicitObservationsWithoutInferringQuota() throws {
        var state = NativeBridgeReading()
        try state.receive(response(), now: now)
        let current = try XCTUnwrap(state.current)
        XCTAssertEqual(current.hardware["storage_percent"], 75)
        XCTAssertEqual(current.providers.map(\.state), [.present, .limited])
        XCTAssertNil(current.providers.first?.used_percent)
        XCTAssertEqual(current.providers.last?.used_percent, 82)
        XCTAssertNotNil(current.providers.last?.reset_at)
    }

    func testInvalidOrOlderResponseCannotReplaceLastGoodReading() throws {
        var state = NativeBridgeReading()
        try state.receive(response(), now: now)
        let accepted = state.current
        XCTAssertThrowsError(try state.receive(response(hour: "15"), now: now))
        XCTAssertThrowsError(try state.receive(response(state: "guessed"), now: now))
        XCTAssertEqual(state.current, accepted)
        XCTAssertTrue(try XCTUnwrap(state.current).isStale(at: now.addingTimeInterval(121)))
    }

    func testRefusalHidesReadingAndCannotBeOverriddenUntilExplicitPairing() throws {
        var state = NativeBridgeReading()
        try state.receive(response(), now: now)
        state.invalidateCredential()
        XCTAssertNil(state.current)
        XCTAssertTrue(state.requiresNewInvitation)
        XCTAssertThrowsError(try state.receive(response(), now: now))
        state.reset()
        XCTAssertFalse(state.requiresNewInvitation)
        try state.receive(response(), now: now)
        XCTAssertNotNil(state.current)
    }
}
