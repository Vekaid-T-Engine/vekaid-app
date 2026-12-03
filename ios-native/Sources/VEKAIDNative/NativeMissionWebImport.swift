import Foundation

/// Plans additive imports from a VEKAID Web backup or a standalone Atlas missions export.
enum NativeMissionWebImport {
    enum Failure: Error, Equatable { case size, format, malformed, duplicate, capacity, changed }

    struct Preview: Sendable {
        let baseline: [Mission]
        let additions: [Mission]
        let keptCount: Int
        let legacyAddedCount: Int

        func apply(to current: [Mission]) throws -> [Mission] {
            guard current == baseline else { throw Failure.changed }
            return current + additions
        }
    }

    private struct Header: Decodable {
        let format: String
        let schemaVersion: Int
        let version: String
    }

    private struct Body: Decodable {
        let tickets: [Ticket]
        enum CodingKeys: String, CodingKey { case tickets }
        init(from decoder: Decoder) throws {
            let root = try decoder.container(keyedBy: CodingKeys.self)
            var cursor = try root.nestedUnkeyedContainer(forKey: .tickets)
            guard (cursor.count ?? Int.max) <= NativeMissionChanges.maxCount else { throw Failure.capacity }
            var tickets: [Ticket] = []
            while !cursor.isAtEnd { tickets.append(try cursor.decode(Ticket.self)) }
            self.tickets = tickets
        }
    }

    private struct Ticket: Decodable {
        let id: String
        let title: String
        let context: String?
        let outcome: String?
        let constraints: String?
        let acceptance: String?
        let tests: String?
        let proof: String?
        let status: String
        let createdAt: String
        let updatedAt: String
    }

    private struct AtlasHeader: Decodable {
        let schema: String
    }

    private struct LegacyBackup: Decodable {
        struct SnapshotStrings: Decodable {
            let atlas: String?
            let commanddeck: String?
        }
        let legacy: SnapshotStrings?
    }

    private struct LegacySnapshot: Decodable {
        let version: Int?
        let tasks: [LegacyTask]
    }

    private struct LegacyTask: Decodable {
        let id: String
        let title: String
        let status: String
        let created: String?
    }

    static let maxLegacyBytes = 250_000

    private static func legacyRows(_ data: Data, version: Int?, decoder: JSONDecoder) throws -> [LegacyTask] {
        guard data.count <= maxLegacyBytes else { throw Failure.size }
        guard let snapshot = try? decoder.decode(LegacySnapshot.self, from: data),
              snapshot.version == version else { throw Failure.malformed }
        guard snapshot.tasks.count <= 200 else { throw Failure.capacity }
        return snapshot.tasks
    }

    private static func embeddedLegacyRows(_ data: Data, decoder: JSONDecoder) throws -> [LegacyTask] {
        guard let export = try? decoder.decode(LegacyBackup.self, from: data) else { throw Failure.malformed }
        // Web loads Atlas first. Importing the older Command Deck alongside an Atlas snapshot
        // could resurrect tasks intentionally removed in Atlas.
        if let atlas = export.legacy?.atlas {
            return try legacyRows(Data(atlas.utf8), version: 5, decoder: decoder)
        }
        if let commanddeck = export.legacy?.commanddeck {
            return try legacyRows(Data(commanddeck.utf8), version: 4, decoder: decoder)
        }
        return []
    }

    static func plan(_ data: Data, current: [Mission]) throws -> Preview {
        guard !data.isEmpty, data.count <= AcademyWebImport.maxBytes else { throw Failure.size }
        let decoder = JSONDecoder()
        let tickets: [Ticket]
        let legacy: [LegacyTask]
        if (try? decoder.decode(AtlasHeader.self, from: data))?.schema == "vekaid.atlas.tasks.v1" {
            tickets = []
            legacy = try legacyRows(data, version: nil, decoder: decoder)
        } else {
            guard let header = try? decoder.decode(Header.self, from: data),
                  header.format == "vekaid.backup.v23", header.schemaVersion == 2,
                  header.version == AcademyWebImport.webVersion else { throw Failure.format }
            do { tickets = try decoder.decode(Body.self, from: data).tickets }
            catch let failure as Failure { throw failure }
            catch { throw Failure.malformed }
            legacy = try embeddedLegacyRows(data, decoder: decoder)
        }
        let existing = Set(current.compactMap(\.webSourceID))
        var seen = Set<String>()
        var additions: [Mission] = []
        var kept = 0
        let dateFormat = ISO8601DateFormatter()
        dateFormat.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        for row in tickets {
            guard row.id.utf8.count <= 100,
                  row.id.range(of: #"^[A-Za-z0-9][A-Za-z0-9.\-]*\z"#, options: .regularExpression) != nil,
                  row.status == "todo" || row.status == "done",
                  row.createdAt.utf8.count == 24, row.updatedAt.utf8.count == 24,
                  let created = dateFormat.date(from: row.createdAt), dateFormat.string(from: created) == row.createdAt,
                  let updated = dateFormat.date(from: row.updatedAt), dateFormat.string(from: updated) == row.updatedAt,
                  let title = NativeMissionChanges.title(row.title),
                  [row.outcome, row.proof, row.context, row.constraints, row.acceptance, row.tests]
                    .compactMap({ $0 }).allSatisfy({ $0.utf16.count <= NativeMissionChanges.maxNote })
            else { throw Failure.malformed }
            guard seen.insert(row.id).inserted else { throw Failure.duplicate }
            if existing.contains(row.id) { kept += 1; continue }
            // Do not match on title: a coincidentally named local mission is separate.
            additions.append(Mission(title: title, completed: row.status == "done", outcome: row.outcome,
                                    evidence: row.proof, context: row.context, constraints: row.constraints,
                                    acceptance: row.acceptance, tests: row.tests, webSourceID: row.id,
                                    webCreatedAt: row.createdAt, webUpdatedAt: row.updatedAt))
        }
        let ticketCount = additions.count
        for row in legacy {
            // The namespace deliberately matches Atlas and its Command Deck precursor
            // while remaining distinct from real v23 IDs.
            guard row.id.utf8.count <= 80,
                  row.id.range(of: #"^[A-Za-z0-9][A-Za-z0-9._\-]*\z"#, options: .regularExpression) != nil,
                  row.status == "todo" || row.status == "done",
                  row.title.utf16.count <= 120,
                  let title = NativeMissionChanges.title(row.title) else { throw Failure.malformed }
            if let created = row.created {
                guard created.utf8.count == 24,
                      let date = dateFormat.date(from: created), dateFormat.string(from: date) == created
                else { throw Failure.malformed }
            }
            let identifier = "legacy-atlas:" + row.id
            guard seen.insert(identifier).inserted else { throw Failure.duplicate }
            if existing.contains(identifier) { kept += 1; continue }
            additions.append(Mission(title: title, completed: row.status == "done",
                                     webSourceID: identifier, webCreatedAt: row.created))
        }
        let proposal = current + additions
        guard proposal.count <= NativeMissionChanges.maxCount,
              try JSONEncoder().encode(proposal).count <= AcademyWebImport.maxBytes else { throw Failure.capacity }
        return Preview(baseline: current, additions: additions, keptCount: kept,
                       legacyAddedCount: additions.count - ticketCount)
    }
}
