import Foundation

enum NativeSkill: String, Codable, CaseIterable, Identifiable, Sendable {
    case git = "Git", javascript = "JavaScript", security = "Sécurité", devops = "DevOps"
    case linux = "Linux", networks = "Réseaux", python = "Python", activeDirectory = "Active Directory"
    case docker = "Docker", cloud = "Cloud"
    var id: String { rawValue }

    func title(french: Bool) -> String {
        if french { return rawValue }
        switch self {
        case .security: return "Security"
        case .networks: return "Networking"
        default: return rawValue
        }
    }
}

enum NativeEvidenceKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case lab = "Lab reproductible", pullRequest = "Git / PR", test = "Test"
    case project = "Projet", explanation = "Explication technique"
    var id: String { rawValue }

    func title(french: Bool) -> String {
        if french { return rawValue }
        switch self {
        case .lab: return "Reproducible lab"
        case .pullRequest: return "Git / PR"
        case .test: return "Test"
        case .project: return "Project"
        case .explanation: return "Technical explanation"
        }
    }
}

/// Same skill/source/proof/ref/createdAt fields as the original Web register.
struct NativeSkillEvidence: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let skill: NativeSkill
    let source: NativeEvidenceKind
    let proof: String
    let ref: String
    let createdAt: String
}

enum NativeEvidenceRegister {
    static func filtered(_ records: [NativeSkillEvidence], references: Set<String>?) -> [NativeSkillEvidence] {
        guard let references else { return records }
        return records.filter { !$0.ref.isEmpty && references.contains($0.ref) }
    }

    static let maxEntries = 1_000
    static let maxProof = 4_000
    static let maxReference = 1_000
    enum Failure: Error, Equatable { case invalid, incompatible, limit, duplicate, changed }

    struct Import: Sendable {
        let baseline: [NativeSkillEvidence]
        let additions: [NativeSkillEvidence]
        let kept: Int
        func apply(to current: [NativeSkillEvidence]) throws -> [NativeSkillEvidence] {
            guard baseline == current else { throw Failure.changed }
            return current + additions
        }
    }

    private static let nativeBackupFormat = "vekaid.skills-evidence.backup"
    private static let nativeBackupVersion = 1

    private struct NativeBackup: Encodable {
        let format = NativeEvidenceRegister.nativeBackupFormat
        let schemaVersion = NativeEvidenceRegister.nativeBackupVersion
        let skills: [NativeSkillEvidence]
    }

    private struct Header: Decodable {
        let format: String
        let version: String?
        let schemaVersion: Int
    }
    private struct Body: Decodable {
        let skills: [NativeSkillEvidence]
        enum CodingKeys: String, CodingKey { case skills }
        init(from decoder: Decoder) throws {
            let root = try decoder.container(keyedBy: CodingKeys.self)
            var cursor = try root.nestedUnkeyedContainer(forKey: .skills)
            guard (cursor.count ?? Int.max) <= maxEntries else { throw Failure.limit }
            var entries: [NativeSkillEvidence] = []
            while !cursor.isAtEnd { entries.append(try cursor.decode(NativeSkillEvidence.self)) }
            skills = entries
        }
    }

    static func make(skill: NativeSkill, kind: NativeEvidenceKind, proof: String, reference: String,
                     at timestamp: Date = Date(), id: UUID = UUID()) throws -> NativeSkillEvidence {
        let entry = NativeSkillEvidence(id: id.uuidString, skill: skill, source: kind,
                                       proof: proof.trimmingCharacters(in: .whitespacesAndNewlines),
                                       ref: reference.trimmingCharacters(in: .whitespacesAndNewlines),
                                       createdAt: formatter().string(from: timestamp))
        try validate([entry])
        return entry
    }

    static func validate(_ entries: [NativeSkillEvidence]) throws {
        guard entries.count <= maxEntries else { throw Failure.limit }
        let date = formatter()
        var ids = Set<String>()
        for item in entries {
            guard item.id.utf8.count <= 100,
                  item.id.range(of: #"^[A-Za-z0-9][A-Za-z0-9.\-]*\z"#, options: .regularExpression) != nil,
                  !item.proof.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  item.proof.utf16.count <= maxProof, item.ref.utf16.count <= maxReference,
                  item.createdAt.utf8.count == 24,
                  let when = date.date(from: item.createdAt), date.string(from: when) == item.createdAt
            else { throw Failure.invalid }
            guard ids.insert(item.id).inserted else { throw Failure.duplicate }
        }
    }

    static func encode(_ entries: [NativeSkillEvidence]) throws -> Data {
        try validate(entries)
        let bytes = try JSONEncoder().encode(entries)
        guard bytes.count <= AcademyWebImport.maxBytes else { throw Failure.limit }
        return bytes
    }

    static func exportBackup(_ entries: [NativeSkillEvidence]) throws -> Data {
        try validate(entries)
        let bytes = try JSONEncoder().encode(NativeBackup(skills: entries))
        guard bytes.count <= AcademyWebImport.maxBytes else { throw Failure.limit }
        return bytes
    }

    static func importWeb(_ data: Data, current: [NativeSkillEvidence]) throws -> Import {
        try prepareImport(data, current: current, allowNative: false)
    }

    static func importBackup(_ data: Data, current: [NativeSkillEvidence]) throws -> Import {
        try prepareImport(data, current: current, allowNative: true)
    }

    private static func prepareImport(_ data: Data, current: [NativeSkillEvidence],
                                      allowNative: Bool) throws -> Import {
        guard !data.isEmpty, data.count <= AcademyWebImport.maxBytes else { throw Failure.limit }
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(Header.self, from: data) else { throw Failure.incompatible }
        let web = header.schemaVersion == 2 && header.format == "vekaid.backup.v23" &&
                  header.version == AcademyWebImport.webVersion
        let native = allowNative && header.schemaVersion == nativeBackupVersion &&
                     header.format == nativeBackupFormat && header.version == nil
        guard web || native else { throw Failure.incompatible }
        let source = try decoder.decode(Body.self, from: data).skills
        try validate(source)
        let existing = Set(current.map(\.id))
        let novel = source.filter { !existing.contains($0.id) }
        _ = try encode(current + novel)
        return Import(baseline: current, additions: novel, kept: source.count - novel.count)
    }

    private static func formatter() -> ISO8601DateFormatter {
        let date = ISO8601DateFormatter()
        date.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return date
    }
}

struct NativeEvidenceStore {
    let path: URL

    static func appStore() throws -> Self {
        let fileManager = FileManager.default
        let directory = try NativeAccounts.personalFolder("VEKAID-Local")
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return Self(path: directory.appendingPathComponent("skill-evidence-v1.json"))
    }

    func load() throws -> [NativeSkillEvidence] {
        do {
            let data = try AcademyWebImport.readSelectedFile(path)
            let entries = try JSONDecoder().decode([NativeSkillEvidence].self, from: data)
            try NativeEvidenceRegister.validate(entries)
            return entries
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return []
        }
    }

    func save(_ entries: [NativeSkillEvidence]) throws {
        let data = try NativeEvidenceRegister.encode(entries)
        #if os(iOS)
        try data.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: path, options: [.atomic])
        #endif
    }
}
