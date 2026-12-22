import Foundation

struct Mission: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var title: String
    var completed = false
    var outcome: String?
    var evidence: String?
    var context: String?
    var constraints: String?
    var acceptance: String?
    var tests: String?
    var webSourceID: String?
    var webCreatedAt: String?
    var webUpdatedAt: String?
    /// The Studio kind this mission was created from (`NativeStudioKind.rawValue`), if any.
    /// Optional and absent from older data: decoding stays compatible, and nothing is inferred.
    var studio: String?

    /// The ticket list surfaces the same outcome/context precedence as VEKAID Web.
    /// No sorting, storage or migration change, and the original note stays intact.
    var workPreview: String? {
        [outcome, context].compactMap { $0 }
            .compactMap(NativeMissionChanges.note).first
    }
}

/// A local continuation cue, never inferred priority, urgency or externally sourced status.
enum NativeMissionNext: Equatable {
    case loading, unavailable, empty, resume(Mission)

    static func resolve(_ missions: [Mission], loaded: Bool, failed: Bool) -> Self {
        if failed { return .unavailable }
        guard loaded else { return .loading }
        return missions.first(where: { !$0.completed }).map(Self.resume) ?? .empty
    }
}

enum NativeMissionFilter: String, CaseIterable, Identifiable {
    case all, active, done
    var id: String { rawValue }

    func apply(_ entries: [Mission], query: String) -> [Mission] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return entries.filter { e in
            let status = self == .all || (self == .done) == e.completed
            return status && (term.isEmpty || [e.title, e.outcome, e.evidence, e.context, e.constraints, e.acceptance, e.tests]
                .compactMap { $0 }.contains { $0.localizedStandardContains(term) })
        }
    }
}

enum NativeMissionChanges {
    static let maxCount = 1000
    static let maxTitle = 200
    static let maxNote = 4000

    static func title(_ text: String) -> String? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return (1...maxTitle).contains(value.utf16.count) ? value : nil
    }
    static func note(_ text: String) -> String? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
    static func appendNew(_ candidate: Mission, to current: [Mission]) -> [Mission]? {
        guard current.count < maxCount, !current.contains(where: { $0.id == candidate.id }),
              candidate.webSourceID == nil, !candidate.completed,
              let validated = edit(candidate, title: candidate.title, outcome: candidate.outcome ?? "",
                                   evidence: candidate.evidence ?? "", completed: false,
                                   context: candidate.context, constraints: candidate.constraints,
                                   acceptance: candidate.acceptance, tests: candidate.tests)
        else { return nil }
        return current + [validated]
    }

    static func edit(_ older: Mission, title: String, outcome: String,
                     evidence: String, completed: Bool, context: String? = nil,
                     constraints: String? = nil, acceptance: String? = nil, tests: String? = nil) -> Mission? {
        let limits = [outcome, evidence, context, constraints, acceptance, tests]
        guard let cleanTitle = self.title(title),
              limits.compactMap({ $0 }).allSatisfy({ $0.utf16.count <= maxNote }) else { return nil }
        var result = older
        result.title = cleanTitle
        result.completed = completed
        result.outcome = note(outcome)
        result.evidence = note(evidence)
        if let context { result.context = note(context) }
        if let constraints { result.constraints = note(constraints) }
        if let acceptance { result.acceptance = note(acceptance) }
        if let tests { result.tests = note(tests) }
        return result
    }
}
