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
    enum Result { case saved, alreadySaved }

    @MainActor static func capture(_ article: NativeBriefingArticle, content: NativeBriefingContent) throws -> Result {
        let store = try NativeWorkspaceStore.defaultStore()
        var snapshot = try store.load()
        let digest = SHA256.hash(data: Data(article.url.absoluteString.utf8))
        let id = "article-" + digest.map { String(format: "%02x", $0) }.joined()
        if snapshot[.notes].contains(where: { $0.id == id }) { return .alreadySaved }
        let title = String(decoding: content.title.utf16.prefix(200), as: UTF16.self)
        let body = [article.displaySource, article.date, article.url.absoluteString, content.language,
                    "", String(content.summary.prefix(280))].joined(separator: "\n")
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let entry = NativeWorkspace.Entry(id: id, date: formatter.string(from: Date()), title: title, body: body)
        snapshot[.notes].insert(entry, at: 0)
        try store.save(snapshot)
        return .saved
    }
}
#endif
