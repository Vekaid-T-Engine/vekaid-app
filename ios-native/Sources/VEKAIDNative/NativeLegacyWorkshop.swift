import Foundation

/// The four original mini-lab answers and three journals have a separate contract
/// from Academy, Workspace, and the skill-evidence register.
enum NativeLegacyWorkshop {
    struct Review: Codable, Equatable, Hashable {
        let code, explanation: String
    }
    struct Entry: Codable, Equatable, Hashable {
        let text, date: String
    }
    struct State: Codable, Equatable {
        var answers: [String: Int] = [:]
        var notes: [Review] = []
        var flow: [Entry] = []
        var proof: [Entry] = []
    }
    struct Plan {
        let baseline: State
        let result: State
        let added: Int
        let kept: Int
    }
    enum Rejection: Error, Equatable { case incompatible, absent, invalid, limit, changed }
    private struct Backup: Decodable {
        let format, version: String
        let schemaVersion: Int
        let legacy: Legacy
    }
    private struct Legacy: Decodable { let intel: String? }
    private struct Export: Codable {
        let format: String
        let schemaVersion: Int
        let workshop: State
    }
    private static let exportFormat = "vekaid.native.workshop"
    static let maxEntries = 250
    static let maxText = 4_000

    static func plan(_ bytes: Data, current: State) throws -> Plan {
        guard !bytes.isEmpty, bytes.count <= AcademyWebImport.maxBytes else { throw Rejection.limit }
        let decoder = JSONDecoder()
        let source: State
        if let native = try? decoder.decode(Export.self, from: bytes) {
            guard native.format == exportFormat, native.schemaVersion == 1 else { throw Rejection.incompatible }
            source = native.workshop
        } else {
            guard let backup = try? decoder.decode(Backup.self, from: bytes),
                  backup.format == "vekaid.backup.v23", backup.schemaVersion == 2,
                  backup.version == AcademyWebImport.webVersion else { throw Rejection.incompatible }
            guard let raw = backup.legacy.intel, !raw.isEmpty else { throw Rejection.absent }
            source = try decoder.decode(State.self, from: Data(raw.utf8))
        }
        try validate(source)
        try validate(current)
        var merged = current
        var added = 0, kept = 0
        for (index, answer) in source.answers {
            if current.answers[index] != nil { kept += 1 }
            else { merged.answers[index] = answer; added += 1 }
        }
        func combine<T: Hashable>(_ baseline: [T], _ incoming: [T]) -> [T] {
            var known = Set(baseline)
            return baseline + incoming.filter { item in
                if known.insert(item).inserted { added += 1; return true }
                kept += 1
                return false
            }
        }
        merged.notes = combine(current.notes, source.notes)
        merged.flow = combine(current.flow, source.flow)
        merged.proof = combine(current.proof, source.proof)
        _ = try encoded(merged)
        return Plan(baseline: current, result: merged, added: added, kept: kept)
    }

    static func validText(_ string: String) -> Bool {
        string.utf16.count <= maxText && !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func correctAnswers(_ state: State) -> Int {
        [0, 1, 2, 0].enumerated().filter { state.answers[String($0.offset)] == $0.element }.count
    }

    static func validate(_ state: State) throws {
        guard [state.notes.count, state.flow.count, state.proof.count].allSatisfy({ $0 <= maxEntries })
        else { throw Rejection.limit }
        let formatter = dateFormatter()
        guard state.answers.allSatisfy({ ["0", "1", "2", "3"].contains($0.key) && (0...2).contains($0.value) }),
              state.notes.allSatisfy({ validText($0.code) && validText($0.explanation) }),
              (state.flow + state.proof).allSatisfy({ row in
                  guard validText(row.text), row.date.utf8.count == 24,
                        let date = formatter.date(from: row.date) else { return false }
                  return formatter.string(from: date) == row.date
              }) else { throw Rejection.invalid }
    }

    static func dateFormatter() -> ISO8601DateFormatter {
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return format
    }

    static func export(_ state: State) throws -> Data {
        try validate(state)
        let bytes = try JSONEncoder().encode(Export(format: exportFormat, schemaVersion: 1, workshop: state))
        guard bytes.count <= AcademyWebImport.maxBytes else { throw Rejection.limit }
        return bytes
    }

    static func encoded(_ state: State) throws -> Data {
        try validate(state)
        let bytes = try JSONEncoder().encode(state)
        guard bytes.count <= AcademyWebImport.maxBytes else { throw Rejection.limit }
        return bytes
    }
}

struct NativeLegacyWorkshopStore {
    let path: URL

    static func appStore() throws -> Self {
        let manager = FileManager.default
        let directory = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                        appropriateFor: nil, create: true).appendingPathComponent("VEKAID-Local", isDirectory: true)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        return Self(path: directory.appendingPathComponent("legacy-workshop-v1.json"))
    }

    func load() throws -> NativeLegacyWorkshop.State {
        do {
            let data = try AcademyWebImport.readSelectedFile(path)
            let snapshot = try JSONDecoder().decode(NativeLegacyWorkshop.State.self, from: data)
            try NativeLegacyWorkshop.validate(snapshot)
            return snapshot
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return .init()
        }
    }

    func save(_ proposal: NativeLegacyWorkshop.State, replacing baseline: NativeLegacyWorkshop.State) throws {
        guard try load() == baseline else { throw NativeLegacyWorkshop.Rejection.changed }
        let encoded = try NativeLegacyWorkshop.encoded(proposal)
        #if os(iOS)
        try encoded.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try encoded.write(to: path, options: .atomic)
        #endif
    }
}
