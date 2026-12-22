import Foundation

/// Explicit export of missions only. Never includes authentication or any other stores.
enum NativeMissionBackup {
    static let schema = "vekaid.native.missions.backup.v1"

    struct Header: Decodable { let schema: String }
    private struct File: Codable {
        let schema: String
        let missions: [Mission]
    }

    static func plan(_ data: Data, current: [Mission]) throws -> NativeMissionWebImport.Preview {
        guard !data.isEmpty, data.count <= AcademyWebImport.maxBytes else { throw NativeMissionWebImport.Failure.size }
        guard let file = try? JSONDecoder().decode(File.self, from: data), file.schema == schema else {
            throw NativeMissionWebImport.Failure.format
        }
        try validate(file.missions)
        var ids = Set(current.map(\.id))
        var sources = Set(current.compactMap(\.webSourceID))
        var added: [Mission] = []
        for mission in file.missions {
            guard !ids.contains(mission.id) else { continue }
            if let source = mission.webSourceID, sources.contains(source) { continue }
            ids.insert(mission.id)
            if let source = mission.webSourceID { sources.insert(source) }
            added.append(mission)
        }
        let proposal = current + added
        guard proposal.count <= NativeMissionChanges.maxCount,
              try JSONEncoder().encode(proposal).count <= AcademyWebImport.maxBytes else {
            throw NativeMissionWebImport.Failure.capacity
        }
        return .init(baseline: current, additions: added, keptCount: file.missions.count - added.count,
                     legacyAddedCount: 0)
    }

    static func encode(_ missions: [Mission]) throws -> Data {
        try validate(missions)
        let bytes = try JSONEncoder().encode(File(schema: schema, missions: missions))
        guard bytes.count <= AcademyWebImport.maxBytes else { throw NativeMissionWebImport.Failure.size }
        return bytes
    }

    static func readPlan(_ data: Data, current: [Mission]) throws -> NativeMissionWebImport.Preview {
        guard !data.isEmpty, data.count <= AcademyWebImport.maxBytes else { throw NativeMissionWebImport.Failure.size }
        if (try? JSONDecoder().decode(Header.self, from: data))?.schema == schema {
            return try plan(data, current: current)
        }
        return try NativeMissionWebImport.plan(data, current: current)
    }

    private static func validate(_ missions: [Mission]) throws {
        guard missions.count <= NativeMissionChanges.maxCount else { throw NativeMissionWebImport.Failure.capacity }
        var ids = Set<UUID>()
        var sources = Set<String>()
        for item in missions {
            guard NativeMissionChanges.title(item.title) == item.title,
                  [item.context, item.outcome, item.constraints, item.acceptance, item.tests, item.evidence]
                    .compactMap({ $0 }).allSatisfy({ $0.utf16.count <= NativeMissionChanges.maxNote }),
                  validTime(item.webCreatedAt), validTime(item.webUpdatedAt) else {
                throw NativeMissionWebImport.Failure.malformed
            }
            guard ids.insert(item.id).inserted else { throw NativeMissionWebImport.Failure.duplicate }
            if let source = item.webSourceID {
                guard source.utf8.count <= 100,
                      source.range(of: #"^(?:legacy-atlas:[A-Za-z0-9][A-Za-z0-9._\-]{0,79}|[A-Za-z0-9][A-Za-z0-9.\-]*)\z"#,
                                   options: .regularExpression) != nil else {
                    throw NativeMissionWebImport.Failure.malformed
                }
                guard sources.insert(source).inserted else { throw NativeMissionWebImport.Failure.duplicate }
            } else if item.webCreatedAt != nil || item.webUpdatedAt != nil {
                throw NativeMissionWebImport.Failure.malformed
            }
        }
    }

    private static func validTime(_ value: String?) -> Bool {
        guard let value else { return true }
        guard value.utf8.count == 24 else { return false }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: value).map { iso.string(from: $0) == value } ?? false
    }
}
