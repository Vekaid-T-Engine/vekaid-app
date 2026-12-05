import Foundation

/// Historical public Web snapshot, not GitHub account data or a live agent status.
struct NativeWorkBoard: Decodable {
    enum Status: String, Decodable, CaseIterable {
        case open, merged
    }

    struct Entry: Decodable, Identifiable {
        let n: Int
        let title, group, branch: String
        let status: Status
        var id: Int { n }
    }

    let observed, webCommit: String
    let entries: [Entry]

    static func local() throws -> Self {
        guard let url = Bundle.module.url(forResource: "work-board-web", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let bytes = try Data(contentsOf: url)
        guard bytes.count <= 64_000 else { throw CocoaError(.fileReadTooLarge) }
        let board = try JSONDecoder().decode(Self.self, from: bytes)
        guard !board.entries.isEmpty,
              Set(board.entries.map(\.id)).count == board.entries.count,
              board.entries.allSatisfy({ $0.n > 0 && !$0.title.isEmpty && !$0.group.isEmpty && !$0.branch.isEmpty })
        else { throw CocoaError(.fileReadCorruptFile) }
        return board
    }

    var groups: [String] {
        Set(entries.map(\.group)).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    func filtered(query: String, group: String?, status: Status?) -> [Entry] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = term.hasPrefix("#") ? String(term.dropFirst()) : term
        return entries.filter { row in
            (group == nil || row.group == group) && (status == nil || row.status == status) &&
                (normalized.isEmpty || ["\(row.n)", row.title, row.group, row.branch]
                    .joined(separator: " ").localizedStandardContains(normalized))
        }
    }
}
