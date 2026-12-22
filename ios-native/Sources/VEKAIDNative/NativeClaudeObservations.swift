import Foundation

/// Local, historical observations. No link, command or connection is derived from this data.
struct NativeClaudeObservations: Equatable, Sendable {
    enum Failure: Error { case tooLarge, invalid, duplicate, older }
    enum Status: String, Decodable, CaseIterable, Sendable {
        case stoppedLimit = "stopped_limit", waitingUser = "waiting_user", notVerified = "not_verified"
        case workingReported = "working_reported", completedReported = "completed_reported"
    }
    enum Source: String, Decodable, Sendable {
        case userScreenshot = "user_screenshot", manualExport = "manual_export", githubReport = "github_report"
    }
    struct Session: Identifiable, Equatable, Sendable {
        let id: String
        let title: String
        let purpose: String
        let benefit: String
        let state: Status
        let source: Source
        let status: String
        let verified: String
        let next: String
    }
    private struct InputRow: Decodable {
        let id, title, purpose, benefit, status, verified, next: String
        let state: Status
        let source: Source
        let links: [String]
    }
    private struct Input: Decodable {
        let schema, observed_at: String
        let sessions: [InputRow]
    }

    static let maxBytes = 120_000
    let observedAt: Date
    let sessions: [Session]

    static func decode(_ data: Data, now: Date = .now, previous: Date? = nil) throws -> Self {
        guard (1...maxBytes).contains(data.count) else { throw Failure.tooLarge }
        let input = try JSONDecoder().decode(Input.self, from: data)
        guard input.schema == "vekaid.claude-sessions.v1", input.sessions.count <= 40,
              let observed = NativeLocalLiveReport.parseDate(input.observed_at),
              observed <= now.addingTimeInterval(60) else { throw Failure.invalid }
        if let previous, observed < previous { throw Failure.older }
        var identifiers = Set<String>()
        let sessions = try input.sessions.map { row in
            let fields = [row.id, row.title, row.purpose, row.benefit, row.status, row.verified, row.next]
            guard fields.allSatisfy({ (1...600).contains($0.utf16.count) &&
                                      !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
                  row.links.count <= 5,
                  row.links.allSatisfy({ $0.hasPrefix("#") && $0.utf16.count <= 600 })
            else { throw Failure.invalid }
            let identifier = row.id.trimmingCharacters(in: .whitespacesAndNewlines)
            guard identifiers.insert(identifier).inserted else { throw Failure.duplicate }
            return Session(id: identifier, title: row.title, purpose: row.purpose,
                           benefit: row.benefit, state: row.state, source: row.source,
                           status: row.status, verified: row.verified, next: row.next)
        }
        return Self(observedAt: observed, sessions: sessions)
    }

    func filtered(search: String, state: Status?, locale: Locale) -> [Session] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return sessions.filter { row in
            guard state == nil || state == row.state else { return false }
            return query.isEmpty || [row.title, row.purpose, row.benefit].contains {
                $0.range(of: query, options: [.caseInsensitive, .diacriticInsensitive], locale: locale) != nil
            }
        }
    }
}
