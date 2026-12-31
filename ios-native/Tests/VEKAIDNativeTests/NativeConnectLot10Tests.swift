import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeConnectLot10Tests: XCTestCase {
    func testTimeoutCopyIsDistinctAndPresenceNeverAuthorizesOrHidesQR() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeLiveCopy.hasCompleteCopy(locale), locale)
            let timeout = NativeLiveCopy.text(.timedOut, locale)
            XCTAssertFalse(timeout.isEmpty, locale)
            XCTAssertNotEqual(timeout, NativeLiveCopy.text(.unavailable, locale), locale)
            XCTAssertNotEqual(timeout, NativeLiveCopy.text(.received, locale), locale)
        }
        XCTAssertEqual(NativeLiveCopy.text(.timedOut, "fr"), "Délai dépassé. Nouvelle tentative automatique.")
        XCTAssertEqual(NativeLiveCopy.text(.timedOut, "en"), "Timed out. Retrying automatically.")
        XCTAssertEqual(NativeLiveCopy.text(.found, "fr"), "Invitation détectée. Confirmez l’association.")

        for french in [true, false] {
            let detected = NativeInvitationPresence.message(.detected, french: french)
            let timedOut = NativeInvitationPresence.message(.timedOut, french: french)
            let unavailable = NativeInvitationPresence.message(.unavailable, french: french)
            let searching = NativeInvitationPresence.message(.searching, french: french)

            XCTAssertTrue(detected.contains("QR"))
            XCTAssertTrue(detected.contains(french ? "sans autoriser" : "does not authorize"))
            XCTAssertTrue(detected.contains(french ? "propre PC" : "own PC"))
            XCTAssertNotEqual(timedOut, unavailable)
            XCTAssertTrue(timedOut.contains("QR") && unavailable.contains("QR"))
            XCTAssertTrue(timedOut.contains(french ? "étape 3" : "step 3"))
            XCTAssertTrue(unavailable.contains(french ? "étape 3" : "step 3"))
            XCTAssertTrue(searching.contains(french ? "réseau local" : "local network"))
            XCTAssertTrue(searching.contains("QR"))
            XCTAssertFalse(detected.contains("http"))
        }
    }

    func testPollingPolicyPausesResumesAndSnapshotExpirationStillApplies() throws {
        var policy = NativeLivePollingPolicy(visible: true, paused: false, hasCredential: true,
                                             requiresNewInvitation: false, busy: false, refreshing: false)
        XCTAssertTrue(policy.canToggle)
        XCTAssertTrue(policy.shouldPoll)
        XCTAssertTrue(policy.canRefresh)

        policy.paused = true
        XCTAssertTrue(policy.canToggle)
        XCTAssertFalse(policy.shouldPoll)
        XCTAssertFalse(policy.canRefresh)
        policy.paused = false
        XCTAssertTrue(policy.shouldPoll)
        XCTAssertTrue(policy.canRefresh)

        policy.busy = true
        XCTAssertFalse(policy.canRefresh)
        policy.busy = false
        policy.refreshing = true
        XCTAssertTrue(policy.shouldPoll)
        XCTAssertFalse(policy.canRefresh)
        policy.refreshing = false
        policy.visible = false
        XCTAssertFalse(policy.shouldPoll)
        policy.visible = true
        policy.requiresNewInvitation = true
        XCTAssertFalse(policy.canToggle)
        XCTAssertFalse(policy.shouldPoll)
        XCTAssertFalse(policy.canRefresh)

        let observed = try XCTUnwrap(NativeLocalLiveReport.parseDate("2027-01-15T08:00:00Z"))
        let payload = Data(#"{"format":"vekaid.live.v1","observed_at":"2027-01-15T08:00:00Z","providers":[],"hardware":{"cpu_percent":25}}"#.utf8)
        let report = try NativeLocalLiveReport.decode(payload, now: observed)
        XCTAssertFalse(report.isStale(at: observed.addingTimeInterval(119.99)))
        XCTAssertTrue(report.isStale(at: observed.addingTimeInterval(120)))

        var reading = NativeBridgeReading()
        try reading.receive(payload, now: observed)
        XCTAssertNotNil(reading.current)
        reading.invalidateCredential()
        XCTAssertNil(reading.current)
        XCTAssertTrue(reading.requiresNewInvitation)
        XCTAssertThrowsError(try reading.receive(payload, now: observed))
        reading.reset()
        XCTAssertFalse(reading.requiresNewInvitation)
        try reading.receive(payload, now: observed)
        XCTAssertNotNil(reading.current)
    }

    func testLateTicketsAreRejectedAfterDisconnectOrLifecycleInvalidation() {
        var epoch = NativeLiveRequestEpoch()
        let refreshTicket = epoch.value
        let pairTicket = epoch.value
        XCTAssertTrue(epoch.isCurrent(refreshTicket))
        XCTAssertTrue(epoch.isCurrent(pairTicket))
        XCTAssertFalse(epoch.isCurrent(nil))

        epoch.advance()
        XCTAssertFalse(epoch.isCurrent(refreshTicket))
        XCTAssertFalse(epoch.isCurrent(pairTicket))
        XCTAssertTrue(epoch.isCurrent(epoch.value))

        epoch.advance()
        XCTAssertFalse(epoch.isCurrent(1))
        XCTAssertTrue(epoch.isCurrent(2))
    }
}
