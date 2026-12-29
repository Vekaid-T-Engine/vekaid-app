import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

/// Publication metadata is independent of the last good edition. It cannot replace its contents.
struct NativeBriefingPublication: Decodable, Sendable {
    enum Outcome: String, Decodable, Equatable, Sendable {
        case published, failed
        case noNewItems = "no-new-items"
    }
    let outcome: Outcome
    let at: Date
    let generatedAt: Date?
    let items: Int?

    static func decode(_ data: Data, now: Date = Date()) throws -> Self {
        guard !data.isEmpty, data.count <= 16_384 else { throw NativeBriefingFailure.oversized }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let value = try decoder.singleValueContainer().decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: value) { return date }
            formatter.formatOptions = [.withInternetDateTime]
            guard let date = formatter.date(from: value) else { throw NativeBriefingFailure.malformed }
            return date
        }
        let state = try decoder.decode(Self.self, from: data)
        guard state.at <= now.addingTimeInterval(300),
              state.generatedAt.map({ $0 <= state.at.addingTimeInterval(300) }) ?? true,
              state.items.map({ (1...15).contains($0) }) ?? true else { throw NativeBriefingFailure.malformed }
        if state.outcome == .published, (state.generatedAt == nil || state.items == nil) { throw NativeBriefingFailure.malformed }
        return state
    }

    static func load() async -> Self? {
        do { return try decode(await NativeBriefingTransport.get(.live, publication: true)) }
        catch NativeBriefingFailure.connection {
            // Retry a transient transport interruption once; never retry a rate limit,
            // invalid metadata or a rejected origin. The edition cache stays independent.
            do {
                try await Task.sleep(nanoseconds: 2_000_000_000)
                try Task.checkCancellation()
                return try decode(await NativeBriefingTransport.get(.live, publication: true))
            } catch { return nil }
        }
        catch { return nil } // unavailable metadata never invalidates the available edition
    }

    func isRelevant(to edition: Date?, now: Date = Date()) -> Bool {
        now.timeIntervalSince(at) <= 36 * 3600 && at >= (edition ?? .distantPast)
    }
}

#if canImport(CryptoKit)
/// Reuse the existing, strictly validated Workspace v21 format. No schema migration.
enum NativeBriefingCapture {
    typealias Result = NativeWorkspaceCapture.Result
    typealias Conflict = NativeWorkspaceCapture.Conflict

    static func digest(_ url: URL) -> String {
        SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    @MainActor static func capture(_ article: NativeBriefingArticle, content: NativeBriefingContent) throws -> Result {
        try capture(url: article.url, title: content.title, source: article.displaySource,
                    date: article.date, language: content.language, summary: String(content.summary.prefix(280)))
    }

    @MainActor static func capture(url: URL, title: String, source: String, date: String,
                                   language: String, summary: String) throws -> Result {
        guard NativeBriefingArticle.isPublicReference(url) else { throw NativeWorkspace.Rejection.schema }
        let id = "article-" + digest(url)
        let header = [source, date].map { $0.components(separatedBy: .newlines).joined(separator: " ") }
        let body = (header + [url.absoluteString, language, "", summary]).joined(separator: "\n")
        return try NativeWorkspaceCapture.capture(id: id, title: title, body: body)
    }
}
#endif
