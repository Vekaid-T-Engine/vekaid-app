import Foundation
import CoreFoundation

/// A deliberate, local-only import of the existing Workspace v21 export.
/// Historical missions, Academy progress, auth and telemetry have separate contracts.
enum NativeWorkspace {
    enum Group: String, Codable, CaseIterable, Identifiable {
        case notes, studio, audit
        var id: String { rawValue }
    }
    struct Entry: Codable, Equatable, Identifiable {
        let id: String
        let date: String
        let title: String
        let body: String
    }
    struct Snapshot: Codable, Equatable {
        var version = 21
        var data: [String: [Entry]] = Dictionary(
            uniqueKeysWithValues: Group.allCases.map { ($0.rawValue, []) }
        )
        subscript(group: Group) -> [Entry] {
            get { data[group.rawValue, default: []] }
            set { data[group.rawValue] = newValue }
        }
        var count: Int { data.values.reduce(0) { $0 + $1.count } }
    }
    struct Merge {
        var snapshot: Snapshot
        var added = 0
        var unchanged = 0
        var conflicts = 0
    }
    enum Rejection: Error, Equatable {
        case size, schema, duplicates, groupLimit, changed
    }
    enum TrashFailure: Error { case full }
    struct TrashRecord: Codable, Equatable, Identifiable {
        let id: UUID
        let group: Group
        let entry: Entry
        let index: Int
        let removedAt: Date
    }

    static let trashLimit = 20
    static let maxBytes = 5_000_000
    static let groupLimit = 1_000

    static func decode(_ source: Data) throws -> Snapshot {
        guard !source.isEmpty, source.count <= maxBytes else { throw Rejection.size }
        guard let object = try JSONSerialization.jsonObject(with: source) as? [String: Any],
              Set(object.keys) == ["version", "data"],
              let version = object["version"] as? NSNumber,
              CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.doubleValue == 21,
              let data = object["data"] as? [String: Any],
              Set(data.keys) == Set(Group.allCases.map(\.rawValue))
        else { throw Rejection.schema }
        for group in Group.allCases {
            guard let entries = data[group.rawValue] as? [[String: Any]]
            else { throw Rejection.schema }
            guard entries.count <= groupLimit else { throw Rejection.groupLimit }
            guard entries.allSatisfy({ Set($0.keys) == ["id", "date", "title", "body"] })
            else { throw Rejection.schema }
        }
        let result = try JSONDecoder().decode(Snapshot.self, from: source)
        try validate(result)
        return result
    }

    static func encode(_ snapshot: Snapshot) throws -> Data {
        try validate(snapshot)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let payload = try encoder.encode(snapshot)
        guard payload.count <= maxBytes else { throw Rejection.size }
        return payload
    }

    static func validate(_ snapshot: Snapshot) throws {
        guard snapshot.version == 21,
              Set(snapshot.data.keys) == Set(Group.allCases.map(\.rawValue))
        else { throw Rejection.schema }
        for group in Group.allCases {
            let entries = snapshot[group]
            guard entries.count <= groupLimit else { throw Rejection.groupLimit }
            guard Set(entries.map(\.id)).count == entries.count else { throw Rejection.duplicates }
            guard entries.allSatisfy({
                (1...256).contains($0.id.utf16.count) &&
                !$0.id.contains(where: \.isNewline) &&
                (1...128).contains($0.date.utf16.count) &&
                (1...200).contains($0.title.utf16.count) &&
                !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                $0.body.utf16.count <= 20_000
            }) else { throw Rejection.schema }
        }
    }

    static func merge(local: Snapshot, incoming: Snapshot) throws -> Merge {
        try validate(local)
        try validate(incoming)
        var outcome = Merge(snapshot: local)
        for group in Group.allCases {
            let existing = Dictionary(uniqueKeysWithValues: local[group].map { ($0.id, $0) })
            var appended: [Entry] = []
            for entry in incoming[group] {
                if let current = existing[entry.id] {
                    if current == entry { outcome.unchanged += 1 }
                    else { outcome.conflicts += 1 }
                } else {
                    appended.append(entry)
                    outcome.added += 1
                }
            }
            outcome.snapshot[group] = local[group] + appended
        }
        _ = try encode(outcome.snapshot) // check limits before proposing a commit
        return outcome
    }

    /// Local annotations only; this does not change remote Guardian audit evidence.
    static func edited(_ snapshot: Snapshot, group: Group, replacing expected: Entry?,
                       title: String, body: String, now: Date = Date(), newID: UUID = UUID()) throws -> Snapshot {
        try validate(snapshot)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        var next = snapshot
        if let expected {
            guard let index = next[group].firstIndex(where: { $0.id == expected.id }),
                  next[group][index] == expected else { throw Rejection.changed }
            next[group][index] = Entry(id: expected.id, date: expected.date, title: cleanTitle, body: body)
        } else {
            let time = ISO8601DateFormatter()
            time.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            next[group].insert(Entry(id: newID.uuidString, date: time.string(from: now),
                                    title: cleanTitle, body: body), at: 0)
        }
        _ = try encode(next)
        return next
    }

    /// Delete only the entry the user saw, never a newer version or a matching ID in another group.
    static func removing(_ snapshot: Snapshot, group: Group, expected: Entry) throws -> Snapshot {
        try validate(snapshot)
        guard let index = snapshot[group].firstIndex(where: { $0.id == expected.id }),
              snapshot[group][index] == expected else { throw Rejection.changed }
        var copy = snapshot
        copy[group].remove(at: index)
        return copy
    }

    /// An undo never overwrites a note restored or edited from another route/import.
    static func restoring(_ snapshot: Snapshot, group: Group, entry: Entry, index: Int) throws -> Snapshot {
        try validate(snapshot)
        guard !snapshot[group].contains(where: { $0.id == entry.id }) else { throw Rejection.changed }
        var next = snapshot
        next[group].insert(entry, at: max(0, min(index, next[group].count)))
        _ = try encode(next)
        return next
    }

    static func boundedRead(_ url: URL) throws -> Data {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values.isRegularFile == true, let size = values.fileSize,
              size > 0, size <= maxBytes else { throw Rejection.size }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var buffer = Data()
        while buffer.count <= maxBytes {
            let limit = min(65536, maxBytes + 1 - buffer.count)
            guard let piece = try handle.read(upToCount: limit), !piece.isEmpty else { break }
            buffer.append(piece)
        }
        guard buffer.count <= maxBytes else { throw Rejection.size }
        return buffer
    }
}

/// Explicit local capture of a saved mission or curriculum card. Existing v21 backups still work.
enum NativeWorkspaceCapture {
    enum Result: Equatable { case saved, alreadySaved }
    enum Conflict: Error { case inTrash }

    @MainActor static func capture(id: String, title: String, body: String, now: Date = Date()) throws -> Result {
        let store = try NativeWorkspaceStore.defaultStore()
        var snapshot = try store.load()
        guard !snapshot[.notes].contains(where: { $0.id == id }) else { return .alreadySaved }
        if try store.trash(in: snapshot).contains(where: { $0.group == .notes && $0.entry.id == id }) {
            throw Conflict.inTrash
        }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let safeTitle = String(decoding: title.utf16.prefix(200), as: UTF16.self)
        let entry = NativeWorkspace.Entry(id: id, date: formatter.string(from: now), title: safeTitle, body: body)
        snapshot[.notes].insert(entry, at: 0)
        try store.save(snapshot)
        return .saved
    }
}

struct NativeWorkspaceStore {
    let path: URL
    static func defaultStore() throws -> Self {
        let manager = FileManager.default
        let dir = try NativeAccounts.personalFolder("VEKAID-Local")
        try manager.createDirectory(at: dir, withIntermediateDirectories: true)
        return Self(path: dir.appendingPathComponent("workspace-v21.json"))
    }
    func load() throws -> NativeWorkspace.Snapshot {
        do { return try NativeWorkspace.decode(NativeWorkspace.boundedRead(path)) }
        catch let failure as CocoaError where failure.code == .fileReadNoSuchFile {
            return .init()
        }
    }
    private var trashPath: URL { path.deletingLastPathComponent().appendingPathComponent(path.lastPathComponent + ".trash-v1.json") }

    private func readTrashJournal() throws -> [NativeWorkspace.TrashRecord] {
        do {
            let bytes = try NativeWorkspace.boundedRead(trashPath)
            let records = try JSONDecoder().decode([NativeWorkspace.TrashRecord].self, from: bytes)
            try validateTrash(records)
            return records
        } catch let failure as CocoaError where failure.code == .fileReadNoSuchFile || failure.code == .fileNoSuchFile {
            return []
        }
    }

    private func validateTrash(_ records: [NativeWorkspace.TrashRecord]) throws {
        guard records.count <= NativeWorkspace.trashLimit,
              Set(records.map(\.id)).count == records.count else { throw NativeWorkspace.Rejection.schema }
        for item in records {
            guard (0..<NativeWorkspace.groupLimit).contains(item.index),
                  item.removedAt.timeIntervalSinceReferenceDate.isFinite else { throw NativeWorkspace.Rejection.schema }
            var single = NativeWorkspace.Snapshot()
            single[item.group] = [item.entry]
            try NativeWorkspace.validate(single)
        }
    }

    private func writeTrash(_ records: [NativeWorkspace.TrashRecord]) throws {
        try validateTrash(records)
        let bytes = try JSONEncoder().encode(records)
        guard bytes.count <= NativeWorkspace.maxBytes else { throw NativeWorkspace.Rejection.size }
        #if os(iOS)
        try bytes.write(to: trashPath, options: [.atomic, .completeFileProtection])
        #else
        try bytes.write(to: trashPath, options: [.atomic])
        #endif
    }

    // The journal is written before deletion. A crash between writes keeps the original
    // entry active; an already restored entry is hidden until the next journal update.
    func trash(in snapshot: NativeWorkspace.Snapshot) throws -> [NativeWorkspace.TrashRecord] {
        try readTrashJournal().filter { item in !snapshot[item.group].contains(item.entry) }
    }

    func moveToTrash(group: NativeWorkspace.Group, expected: NativeWorkspace.Entry) throws -> NativeWorkspace.Snapshot {
        let latest = try load()
        let updated = try NativeWorkspace.removing(latest, group: group, expected: expected)
        guard let index = latest[group].firstIndex(of: expected) else { throw NativeWorkspace.Rejection.changed }
        var records = try trash(in: latest)
        guard records.count < NativeWorkspace.trashLimit else { throw NativeWorkspace.TrashFailure.full }
        records.insert(.init(id: UUID(), group: group, entry: expected, index: index, removedAt: Date()), at: 0)
        try writeTrash(records)
        try save(updated)
        return updated
    }

    func restoreTrash(_ record: NativeWorkspace.TrashRecord) throws -> NativeWorkspace.Snapshot {
        let latest = try load()
        let records = try trash(in: latest)
        guard records.contains(record) else { throw NativeWorkspace.Rejection.changed }
        let restored = try NativeWorkspace.restoring(latest, group: record.group, entry: record.entry, index: record.index)
        // Save the active copy first. If journal cleanup fails, the restored entry still survives.
        try save(restored)
        try? writeTrash(records.filter { $0.id != record.id })
        return restored
    }

    func discardTrash(_ record: NativeWorkspace.TrashRecord) throws {
        let latest = try load()
        let records = try trash(in: latest)
        guard records.contains(record) else { throw NativeWorkspace.Rejection.changed }
        try writeTrash(records.filter { $0.id != record.id })
    }

    func save(_ value: NativeWorkspace.Snapshot) throws {
        let payload = try NativeWorkspace.encode(value)
        #if os(iOS)
        try payload.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try payload.write(to: path, options: [.atomic])
        #endif
    }
}
