import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeDiagnosticsLot9Tests: XCTestCase {
    func testIncidentDraftTracksStartedStateAndLocksChoicesOnlyAfterInput() {
        var draft = NativeIncidentDraft()
        XCTAssertFalse(draft.hasStarted)
        XCTAssertFalse(draft.choicesLocked)

        draft.context = "   "
        XCTAssertFalse(draft.hasStarted)
        draft.context = "Poste du bureau"
        XCTAssertTrue(draft.hasStarted)
        XCTAssertFalse(draft.choicesLocked)

        draft.context = ""
        draft.observations[0] = "  écran figé "
        XCTAssertTrue(draft.hasStarted)
        XCTAssertTrue(draft.choicesLocked)

        // Moving between steps and scopes preserves every answer already entered.
        draft.step = 1
        draft.observations[1] = "CPU à 100 %"
        draft.scope = .shared
        draft.step = 0
        XCTAssertEqual(draft.observations, ["  écran figé ", "CPU à 100 %", "", ""])
        XCTAssertEqual(draft.scope, .shared)

        draft.scenario = .account
        XCTAssertTrue(draft.hasStarted)
        draft.reset()
        XCTAssertEqual(draft, NativeIncidentDraft())

        var blank = NativeIncidentDraft()
        let individual = blank.prompts(true)
        blank.scope = .individual
        XCTAssertEqual(blank.prompts(true)[0], individual[0])
        XCTAssertTrue(blank.prompts(true)[1].hasPrefix("Compare avec un poste fonctionnel autorisé."))
        XCTAssertEqual(blank.prompts(true)[2], individual[2])
        blank.scope = .shared
        XCTAssertTrue(blank.prompts(false)[1].contains("without collecting identifiers"))
        XCTAssertTrue(blank.prompts(false)[3].contains("owner confirmed recovery"))
    }

    func testIncidentLookupOpensTheExactSavedEntryAfterEdit() throws {
        let id = UUID()
        let now = Date(timeIntervalSince1970: 1_798_142_400)

        var snapshot = try NativeWorkspace.edited(NativeWorkspace.Snapshot(), group: .audit,
                                                 replacing: nil, title: "Réseau", body: "Première fiche",
                                                 now: now, newID: id)
        let other = UUID()
        snapshot = try NativeWorkspace.edited(snapshot, group: .audit, replacing: nil,
                                              title: "Réseau", body: "Autre fiche", now: now, newID: other)
        XCTAssertEqual(NativeIncidentLookup.auditEntry(id: id.uuidString, in: snapshot)?.body, "Première fiche")
        XCTAssertEqual(NativeIncidentLookup.auditEntry(id: other.uuidString, in: snapshot)?.body, "Autre fiche")
        XCTAssertNil(NativeIncidentLookup.auditEntry(id: nil, in: snapshot))
        XCTAssertNil(NativeIncidentLookup.auditEntry(id: UUID().uuidString, in: snapshot))

        let saved = try XCTUnwrap(NativeIncidentLookup.auditEntry(id: id.uuidString, in: snapshot))
        let edited = try NativeWorkspace.edited(snapshot, group: .audit, replacing: saved,
                                                title: "Réseau", body: "Fiche éditée", now: now)
        let fresh = try XCTUnwrap(NativeIncidentLookup.auditEntry(id: id.uuidString, in: edited))
        XCTAssertEqual(fresh.id, id.uuidString)
        XCTAssertEqual(fresh.body, "Fiche éditée")
        XCTAssertEqual(fresh.date, saved.date)
        XCTAssertEqual(edited[.audit].filter { $0.id == id.uuidString }.count, 1)
    }

    func testReleaseReviewDraftPreservesInputAndReportsExcludePrivateNotes() {
        var draft = NativeReleaseReviewDraft()
        XCTAssertFalse(draft.isStarted)
        draft.notes = "   "
        XCTAssertFalse(draft.isStarted)
        draft.version = "750d612"
        draft.result = "accepted"
        XCTAssertTrue(draft.isStarted)
        draft.reset()
        XCTAssertEqual(draft, NativeReleaseReviewDraft())

        let record = NativeReleaseReviewRecord(id: UUID(), version: "750d612",
                                               date: Date(timeIntervalSince1970: 1_798_142_400),
                                               result: "anomaly", notes: "secret token et adresse privée",
                                               checked: 3, total: 13)
        for french in [true, false] {
            let report = NativeReleaseReviewReport.text(record, french: french)
            XCTAssertTrue(report.contains("750d612"))
            XCTAssertTrue(report.contains("3/13"))
            XCTAssertFalse(report.contains("secret token"))
            XCTAssertFalse(report.contains("adresse privée"))
            XCTAssertTrue(report.contains(french ? "exclues du rapport partagé" : "excluded from the shared report"))
            XCTAssertFalse(report.contains(french ? "À vérifier" : "Needs verification"))
        }
        XCTAssertEqual(NativeReleaseReviewReport.resultLabel("accepted", french: true), "Acceptée par moi")
        XCTAssertEqual(NativeReleaseReviewReport.resultLabel("anomaly", french: false), "Issue observed")
        XCTAssertEqual(NativeReleaseReviewReport.resultLabel("pending", french: false), "Needs verification")
        XCTAssertEqual(NativeReleaseReviewReport.resultLabel("unexpected", french: true), "À vérifier")

        let data = try? JSONEncoder().encode(record)
        XCTAssertEqual(data.flatMap { try? JSONDecoder().decode(NativeReleaseReviewRecord.self, from: $0) }, record)
    }

    func testObservationStatusesDistinguishUnknownStaleVerifiedAndLegacyHistory() throws {
        let date = Date(timeIntervalSince1970: 1_798_142_400)
        let legacyVerified = Data(#"{"id":"academy","label":"Academy","value":"42","observedAt":null,"available":true}"#.utf8)
        let legacyUnavailable = Data(#"{"id":"storage","label":"Storage","value":"Read failed","available":false}"#.utf8)
        let legacyUnknown = Data(#"{"id":"account","label":"Account","value":"Not verified","available":null}"#.utf8)
        let decoder = JSONDecoder()

        XCTAssertEqual(try decoder.decode(NativeStatusObservation.self, from: legacyVerified).status, .verified)
        XCTAssertEqual(try decoder.decode(NativeStatusObservation.self, from: legacyUnavailable).status, .unavailable)
        XCTAssertEqual(try decoder.decode(NativeStatusObservation.self, from: legacyUnknown).status, .unknown)

        let stale = NativeStatusObservation(id: "briefing", label: "Veille locale", value: "Édition ancienne",
                                            observedAt: date, status: .stale)
        let roundtrip = try JSONDecoder().decode(NativeStatusObservation.self, from: JSONEncoder().encode(stale))
        XCTAssertEqual(roundtrip, stale)
        XCTAssertEqual(roundtrip.status, .stale)

        let unknown = NativeStatusObservation(id: "connect", label: "Connect", value: "Non vérifié",
                                              observedAt: nil, status: .unknown)
        let verified = NativeStatusObservation(id: "academy", label: "Academy", value: "42", observedAt: date,
                                               status: .verified)
        for french in [true, false] {
            let report = NativeVerificationReport.text(rows: [verified, stale, unknown], checkedAt: date, french: french)
            XCTAssertTrue(report.contains("[" + NativeObservationStatus.verified.label(french: french) + "]"))
            XCTAssertTrue(report.contains("[" + NativeObservationStatus.stale.label(french: french) + "]"))
            XCTAssertTrue(report.contains("[" + NativeObservationStatus.unknown.label(french: french) + "]"))
            XCTAssertEqual(Set(NativeObservationStatus.allCasesForTests.map { $0.label(french: french) }).count, 4)
            XCTAssertTrue(report.contains(french ? "sans identifiant de compte" : "without any account identifier"))
            XCTAssertFalse(report.contains("secret"))
        }
        XCTAssertTrue(NativeObservationStatus.verified.systemImage != NativeObservationStatus.stale.systemImage)
        XCTAssertTrue(NativeObservationStatus.stale.systemImage != NativeObservationStatus.unknown.systemImage)

        XCTAssertFalse(NativeVerificationFreshness.isOld(date, now: date.addingTimeInterval(3600)))
        XCTAssertTrue(NativeVerificationFreshness.isOld(date, now: date.addingTimeInterval(3601)))
    }
}

private extension NativeObservationStatus {
    static let allCasesForTests: [NativeObservationStatus] = [.verified, .stale, .unknown, .unavailable]
}
