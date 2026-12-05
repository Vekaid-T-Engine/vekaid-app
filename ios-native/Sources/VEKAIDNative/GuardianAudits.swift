import Foundation

struct GuardianAudit: Equatable, Identifiable {
    enum State: Equatable { case passed, failed, running, cancelled, skipped, unknown }
    let id: Int64
    let branch: String
    let sha: String?
    let updatedAt: Date
    let state: State
    let isMain: Bool
    var link: URL? { URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/\(id)") }
}

struct GuardianReport {
    let checkedAt: Date
    let audits: [GuardianAudit]
    var latestMain: GuardianAudit? { audits.first(where: \.isMain) }
    var passed: Int { audits.filter { $0.state == .passed }.count }
    var failed: Int { audits.filter { $0.state == .failed }.count }
    var other: Int { audits.count - passed - failed }
}

enum GuardianAuditSource {
    static let maxBytes = 1_000_000
    static let endpoint = "https://api.github.com/repos/Vekaid-T-Engine/vekaid-app/actions/workflows/guardian.yml/runs?per_page=10"
    static let history = "https://github.com/Vekaid-T-Engine/vekaid-app/actions/workflows/guardian.yml"
    enum Failure: Error, Equatable { case invalid, unavailable, rateLimited }
    private struct Payload: Decodable { let workflow_runs: [Raw] }
    private struct Raw: Decodable {
        let id: Int64
        let head_branch: String
        let head_sha: String?
        let event: String
        let updated_at: String
        let status: String
        let conclusion: String?
    }

    static func decode(_ data: Data, now: Date) throws -> GuardianReport {
        guard !data.isEmpty, data.count <= maxBytes else { throw Failure.invalid }
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.workflow_runs.count <= 10 else { throw Failure.invalid }
        let clock = ISO8601DateFormatter()
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var seen = Set<Int64>()
        let audits = try payload.workflow_runs.map { raw in
            guard raw.id > 0, seen.insert(raw.id).inserted, (1...255).contains(raw.head_branch.utf8.count),
                  !raw.head_branch.unicodeScalars.contains(where: {
                      CharacterSet.controlCharacters.contains($0)
                      || [0x061C,0x200E,0x200F,0x2028,0x2029,0x202A,0x202B,0x202C,0x202D,0x202E,
                          0x2066,0x2067,0x2068,0x2069].contains($0.value)
                  }), raw.updated_at.utf8.count <= 64,
                  let date = clock.date(from: raw.updated_at) ?? fractional.date(from: raw.updated_at),
                  date.timeIntervalSince(now) <= 300 else { throw Failure.invalid }
            let sha = raw.head_sha.flatMap { value in
                value.utf8.count == 40 && value.utf8.allSatisfy {
                    (48...57).contains($0) || (97...102).contains($0) || (65...70).contains($0)
                } ? String(value.prefix(12)).lowercased() : nil
            }
            return GuardianAudit(id: raw.id, branch: raw.head_branch, sha: sha, updatedAt: date,
                state: state(raw.status, raw.conclusion),
                isMain: raw.head_branch == "main" && !["pull_request", "pull_request_target"].contains(raw.event))
        }
        return GuardianReport(checkedAt: now, audits: audits.sorted {
            $0.updatedAt == $1.updatedAt ? $0.id > $1.id : $0.updatedAt > $1.updatedAt
        })
    }

    static func state(_ status: String, _ conclusion: String?) -> GuardianAudit.State {
        if ["queued", "in_progress", "requested", "waiting", "pending"].contains(status) { return .running }
        guard status == "completed" else { return .unknown }
        switch conclusion {
        case "success": return .passed
        case "failure", "timed_out", "action_required": return .failed
        case "cancelled": return .cancelled
        case "skipped": return .skipped
        default: return .unknown
        }
    }

    static func validateHTTP(status: Int, bytes: Int64, rateRemaining: String?, mediaType: String?) throws {
        if status == 429 || (status == 403 && rateRemaining == "0") { throw Failure.rateLimited }
        guard status == 200 else { throw Failure.unavailable }
        guard bytes <= Int64(maxBytes), let type = mediaType?.lowercased(),
              type == "application/json" || type.hasSuffix("+json") else { throw Failure.invalid }
    }
}
