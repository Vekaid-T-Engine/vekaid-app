import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeClaudeObservationsTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_796_371_200)
    let fixture = """
    {"schema":"vekaid.claude-sessions.v1","observed_at":"2026-12-03T11:00:00Z","sessions":[
      {"id":"obs-1","title":"Équipe produit","purpose":"Mise au point","benefit":"Réduire les doublons",
       "state":"working_reported","source":"manual_export","status":"En cours d’après export",
       "verified":"Journal daté","next":"Lire le bilan suivant","links":["#github"]},
      {"id":"obs-2","title":"Accompagnement","purpose":"Relire l’académie","benefit":"Vérifier le catalogue",
       "state":"waiting_user","source":"user_screenshot","status":"En attente",
       "verified":"Capture datée","next":"Vérifier la prochaine instruction","links":[]}
    ]}
    """

    func testWebSchemaSupportsSearchStateAndSource() throws {
        let report = try NativeClaudeObservations.decode(Data(fixture.utf8), now: now)
        let fr = Locale(identifier: "fr")
        XCTAssertEqual(report.filtered(search: "equipe", state: nil, locale: fr).map(\.id), ["obs-1"])
        XCTAssertEqual(report.filtered(search: "", state: .waitingUser, locale: fr).map(\.id), ["obs-2"])
        XCTAssertEqual(report.sessions.first?.source, .manualExport)
        XCTAssertEqual(report.sessions.last?.next, "Vérifier la prochaine instruction")
    }

    func testRejectsMalformedStatusSourceLinkAndDuplicate() {
        for (original, modified) in [("working_reported","running"),
                                    ("manual_export","automatic"),
                                    ("#github","https://example.invalid"),
                                    ("obs-2"," obs-1 "),
                                    ("Journal daté","   ")] {
            let bytes = Data(fixture.replacingOccurrences(of: original, with: modified).utf8)
            XCTAssertThrowsError(try NativeClaudeObservations.decode(bytes, now: now))
        }
    }

    func testOversizedFutureAndOlderAreRejected() throws {
        let bytes = Data(fixture.utf8)
        let valid = try NativeClaudeObservations.decode(bytes, now: now)
        XCTAssertThrowsError(try NativeClaudeObservations.decode(bytes, now: valid.observedAt.addingTimeInterval(-61)))
        XCTAssertThrowsError(try NativeClaudeObservations.decode(bytes, now: now,
                                                               previous: valid.observedAt.addingTimeInterval(1)))
        XCTAssertThrowsError(try NativeClaudeObservations.decode(Data(repeating: 0, count: 120_001), now: now))
    }

    func testClaudeLimitDoesNotRelaxWindowsLimit() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let size = 68_000
        let data = Data((fixture + String(repeating: " ", count: size - fixture.utf8.count)).utf8)
        try data.write(to: url)
        XCTAssertThrowsError(try NativeLocalLiveReportStore.readBounded(url))
        let raw = try NativeLocalLiveReportStore.readBounded(url, maxBytes: NativeClaudeObservations.maxBytes)
        XCTAssertEqual(raw.count, size)
        XCTAssertEqual(try NativeClaudeObservations.decode(raw, now: now).sessions.count, 2)
    }
}
