import Foundation

struct Mission: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var completed = false
    var outcome: String?
    var evidence: String?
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
            return status && (term.isEmpty || [e.title, e.outcome, e.evidence]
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
    static func edit(_ older: Mission, title: String, outcome: String,
                     evidence: String, completed: Bool) -> Mission? {
        guard let cleanTitle = self.title(title),
              outcome.utf16.count <= maxNote, evidence.utf16.count <= maxNote else { return nil }
        return Mission(id: older.id, title: cleanTitle, completed: completed,
                       outcome: note(outcome), evidence: note(evidence))
    }
}
