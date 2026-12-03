import Foundation

struct NativeEcosystemCatalog: Decodable {
    struct Project: Decodable, Identifiable {
        let id, name, group, lead, summary, stage: String
    }
    struct Role: Decodable, Identifiable {
        let id, provider, title, about, inputs, outputs, example: String
    }
    struct Folder: Decodable, Identifiable {
        let name, description: String
        var id: String { name }
    }
    struct File: Decodable, Identifiable {
        let branch, path, label: String
        var id: String { branch + ":" + path }
    }
    let observed, main_sha, repo: String
    let projects: [Project]
    let roles: [Role]
    let folders: [Folder]
    let files: [File]

    static func local() throws -> Self {
        guard let url = Bundle.module.url(forResource: "ecosystem-web-baseline", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let bytes = try Data(contentsOf: url)
        guard bytes.count <= 250_000 else { throw CocoaError(.fileReadTooLarge) }
        let value = try JSONDecoder().decode(Self.self, from: bytes)
        guard Set(value.projects.map(\.id)).count == value.projects.count,
              Set(value.roles.map(\.id)).count == value.roles.count else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return value
    }
}

struct NativePublicPlaybook: Decodable {
    struct Chapter: Decodable, Identifiable {
        let id, title, body: String
    }
    let version, updated, scope: String
    let chapters: [Chapter]

    static func local() throws -> Self {
        guard let url = Bundle.module.url(forResource: "playbook-public", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let bytes = try Data(contentsOf: url)
        guard bytes.count <= 250_000 else { throw CocoaError(.fileReadTooLarge) }
        let value = try JSONDecoder().decode(Self.self, from: bytes)
        guard value.scope.localizedStandardContains("public"),
              Set(value.chapters.map(\.id)).count == value.chapters.count else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return value
    }
}
