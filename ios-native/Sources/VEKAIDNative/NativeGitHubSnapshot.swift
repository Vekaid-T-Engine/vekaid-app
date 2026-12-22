import Foundation

struct NativeGitHubSnapshot: Decodable, Equatable {
    enum Rejection: Error, Equatable { case size, schema, duplicates }
    struct PullRequest: Decodable, Equatable, Identifiable {
        let number: Int
        let title: String
        let status: String
        var id: Int { number }
        var url: URL {
            NativeGitHubSnapshot.workspaceURL
                .appendingPathComponent("pull").appendingPathComponent(String(number))
        }
        private enum CodingKeys: String, CodingKey { case number, title, status }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            if let n = try? c.decode(Int.self, forKey: .number) { number = n }
            else if let s = try? c.decode(String.self, forKey: .number),
                    let n = Int(s), !s.isEmpty, s.utf8.allSatisfy({ (48...57).contains($0) }) { number = n }
            else { throw Rejection.schema }
            guard (1...9_007_199_254_740_991).contains(number) else { throw Rejection.schema }
            title = try NativeGitHubSnapshot.displayValue(
                c.decodeIfPresent(String.self, forKey: .title) ?? "", max: 140)
            status = try NativeGitHubSnapshot.displayValue(
                c.decodeIfPresent(String.self, forKey: .status) ?? "unknown", max: 20)
        }
    }

    static let maxBytes = 1_000_000
    static let publicRepository = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app")!
    private static let workspaceURL = URL(string: "https://github.com/Vekaid-T-Engine/Vekaid-AI-Ecosystem")!
    let schema: String
    let repository: String
    let observedAt: String
    let pullRequests: [PullRequest]

    private enum CodingKeys: String, CodingKey {
        case schema, repository, observedAt = "observed_at", pullRequests = "pull_requests"
    }
    static func decode(_ source: Data) throws -> Self {
        guard !source.isEmpty, source.count <= maxBytes else { throw Rejection.size }
        let snapshot = try JSONDecoder().decode(Self.self, from: source)
        guard snapshot.schema == "vekaid.github-snapshot.v1",
              snapshot.repository == "Vekaid-T-Engine/Private Workspace",
              snapshot.observedAt.utf8.count <= 64,
              snapshot.observationDate != nil,
              snapshot.pullRequests.count <= 80 else { throw Rejection.schema }
        guard Set(snapshot.pullRequests.map(\.number)).count == snapshot.pullRequests.count else {
            throw Rejection.duplicates
        }
        return snapshot
    }

    var observationDate: Date? {
        let format = ISO8601DateFormatter()
        if let date = format.date(from: observedAt) { return date }
        format.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return format.date(from: observedAt)
    }

    static func read(from url: URL) throws -> Self {
        #if os(iOS) || os(macOS)
        let didAccess = url.startAccessingSecurityScopedResource()
        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
        #endif
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values.isRegularFile == true, let size = values.fileSize,
              size > 0, size <= maxBytes else { throw Rejection.size }
        let reader = try FileHandle(forReadingFrom: url)
        defer { try? reader.close() }
        var data = Data()
        while data.count <= maxBytes {
            let remaining = min(65_536, maxBytes + 1 - data.count)
            guard let chunk = try reader.read(upToCount: remaining), !chunk.isEmpty else { break }
            data.append(chunk)
        }
        return try decode(data)
    }

    private static func displayValue(_ source: String, max: Int) throws -> String {
        let bidi = CharacterSet(charactersIn: "\u{202A}\u{202B}\u{202C}\u{202D}\u{202E}\u{2066}\u{2067}\u{2068}\u{2069}")
        guard source.rangeOfCharacter(from: .controlCharacters.union(bidi)) == nil else {
            throw Rejection.schema
        }
        return String(source.prefix(max))
    }
}
