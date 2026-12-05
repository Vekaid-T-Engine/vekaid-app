import Foundation

enum NativeReleaseCheck: String, Codable, CaseIterable, Identifiable, Sendable {
    case build, security, deploy, title, canonical, robots, sitemap, headings
    case accessibility, performance, links, schema, searchConsole = "search-console", proof
    var id: String { rawValue }

    func copy(french: Bool) -> (title: String, detail: String) {
        switch self {
        case .build: french ? ("Build et tests", "Le projet démarre, les fonctions critiques sont testées et les échecs connus sont documentés.") : ("Build and tests", "Launch the project, test critical functions and document known failures.")
        case .security: french ? ("Sécurité", "Aucun secret exposé, imports validés, dépendances et permissions revues.") : ("Security", "Check for exposed secrets and review imports, dependencies and permissions.")
        case .deploy: french ? ("Déploiement", "La version publique correspond au commit attendu et fonctionne sur mobile.") : ("Deployment", "Confirm the public version matches the expected commit and works on mobile.")
        case .title: french ? ("Title + meta description", "Titre utile et description claire pour chaque page publique importante.") : ("Title + meta description", "Check titles and descriptions on important public pages.")
        case .canonical: french ? ("Canonical + Open Graph", "URL canonique et aperçu social cohérent.") : ("Canonical + Open Graph", "Check the canonical URL and social preview.")
        case .robots: french ? ("robots.txt", "Les pages publiques sont indexables comme prévu et les pages privées ne le sont pas.") : ("robots.txt", "Check intended indexing; robots.txt does not protect private data.")
        case .sitemap: french ? ("sitemap.xml", "Les pages publiques importantes figurent dans le sitemap.") : ("sitemap.xml", "Include important public pages in the sitemap.")
        case .headings: french ? ("Structure H1/H2", "Hiérarchie claire et un H1 principal par page.") : ("H1/H2 structure", "Check heading hierarchy and one main H1 per page.")
        case .accessibility: french ? ("Accessibilité mobile", "Navigation tactile, contrastes, labels et focus vérifiés.") : ("Mobile accessibility", "Check touch navigation, contrast, labels and focus.")
        case .performance: french ? ("Performance", "Images/JS raisonnables, chargement et interactions vérifiés.") : ("Performance", "Check image and script size, load time and responsiveness.")
        case .links: french ? ("Liens cassés", "Les liens externes et internes critiques ont été contrôlés.") : ("Broken links", "Check critical internal and external links.")
        case .schema: french ? ("Données structurées", "Schema.org ajouté seulement lorsqu’il apporte une valeur réelle.") : ("Structured data", "Use Schema.org only when it adds real value.")
        case .searchConsole: french ? ("Google Search Console", "Propriété et indexation vérifiées manuellement si pertinent.") : ("Google Search Console", "Verify ownership and indexing manually when relevant.")
        case .proof: french ? ("Preuves de livraison", "Commit, URL, captures ou résultats de tests enregistrés.") : ("Delivery evidence", "Record the commit, URL, screenshots or test results.")
        }
    }
}

struct NativeReleaseEntry: Codable, Equatable, Sendable {
    enum Status: String, Codable, Sendable { case todo, done }
    let id: NativeReleaseCheck
    let title: String
    let status: Status
    let updatedAt: String
}

enum NativeReleaseChecklist {
    enum Rejection: Error, Equatable { case incompatible, invalid, duplicate, stale }
    struct Preview: Sendable {
        let baseline: [NativeReleaseEntry]
        let added: [NativeReleaseEntry]
        let kept: Int
        func apply(to live: [NativeReleaseEntry]) throws -> [NativeReleaseEntry] {
            guard live == baseline else { throw Rejection.stale }
            return live + added
        }
    }
    private static let nativeFormat = "vekaid.release.native.v1"
    private static let nativeSchema = 1

    private struct Header: Decodable {
        let format: String
        let schemaVersion: Int
        let version: String?
    }
    private struct NativeBackup: Encodable {
        let format = NativeReleaseChecklist.nativeFormat
        let schemaVersion = NativeReleaseChecklist.nativeSchema
        let releases: [NativeReleaseEntry]
    }
    private struct Backup: Decodable {
        let releases: [NativeReleaseEntry]
        enum CodingKeys: String, CodingKey { case releases }
        init(from decoder: Decoder) throws {
            let root = try decoder.container(keyedBy: CodingKeys.self)
            var cursor = try root.nestedUnkeyedContainer(forKey: .releases)
            guard (cursor.count ?? Int.max) <= NativeReleaseCheck.allCases.count else { throw Rejection.invalid }
            var entries: [NativeReleaseEntry] = []
            while !cursor.isAtEnd { entries.append(try cursor.decode(NativeReleaseEntry.self)) }
            releases = entries
        }
    }
    static func encodeBackup(_ entries: [NativeReleaseEntry]) throws -> Data {
        try validate(entries)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(NativeBackup(releases: entries.sorted { $0.id.rawValue < $1.id.rawValue }))
    }

    /// The Web import retains its prior exact format; native backups carry their own schema.
    static func plan(_ data: Data, local: [NativeReleaseEntry]) throws -> Preview {
        let header = try header(of: data)
        guard header.format == "vekaid.backup.v23", header.schemaVersion == 2,
              header.version == AcademyWebImport.webVersion else { throw Rejection.incompatible }
        return try additivePreview(data, local: local)
    }

    static func planNative(_ data: Data, local: [NativeReleaseEntry]) throws -> Preview {
        let header = try header(of: data)
        guard header.format == nativeFormat, header.schemaVersion == nativeSchema,
              header.version == nil else { throw Rejection.incompatible }
        return try additivePreview(data, local: local)
    }

    private static func header(of data: Data) throws -> Header {
        guard !data.isEmpty, data.count <= AcademyWebImport.maxBytes else { throw Rejection.invalid }
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw Rejection.incompatible }
        return header
    }

    private static func additivePreview(_ data: Data, local: [NativeReleaseEntry]) throws -> Preview {
        let remote = try JSONDecoder().decode(Backup.self, from: data).releases
        try validate(remote)
        try validate(local)
        let existing = Set(local.map(\.id))
        let additions = remote.filter { !existing.contains($0.id) }
        return Preview(baseline: local, added: additions, kept: remote.count - additions.count)
    }

    static func set(_ check: NativeReleaseCheck, done: Bool, entries: [NativeReleaseEntry], now: Date = Date()) throws -> [NativeReleaseEntry] {
        try validate(entries)
        let entry = NativeReleaseEntry(id: check, title: check.copy(french: true).title,
                                       status: done ? .done : .todo, updatedAt: formatter().string(from: now))
        return entries.filter { $0.id != check } + [entry]
    }
    static func validate(_ entries: [NativeReleaseEntry]) throws {
        guard entries.count <= NativeReleaseCheck.allCases.count else { throw Rejection.invalid }
        let date = formatter()
        var ids = Set<NativeReleaseCheck>()
        for item in entries {
            guard (1...200).contains(item.title.utf16.count), item.updatedAt.utf8.count == 24,
                  let timestamp = date.date(from: item.updatedAt), date.string(from: timestamp) == item.updatedAt
            else { throw Rejection.invalid }
            guard ids.insert(item.id).inserted else { throw Rejection.duplicate }
        }
    }
    private static func formatter() -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }
}
struct NativeReleaseStore {
    let path: URL
    static func appStore() throws -> Self {
        let fm = FileManager.default
        let folder = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                appropriateFor: nil, create: true).appendingPathComponent("VEKAID-Local", isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        return Self(path: folder.appendingPathComponent("release-checklist-v1.json"))
    }
    func load() throws -> [NativeReleaseEntry] {
        do {
            let rows = try JSONDecoder().decode([NativeReleaseEntry].self, from: AcademyWebImport.readSelectedFile(path))
            try NativeReleaseChecklist.validate(rows)
            return rows
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile { return [] }
    }
    func save(_ rows: [NativeReleaseEntry]) throws {
        try NativeReleaseChecklist.validate(rows)
        let data = try JSONEncoder().encode(rows)
        #if os(iOS)
        try data.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: path, options: [.atomic])
        #endif
    }
}
