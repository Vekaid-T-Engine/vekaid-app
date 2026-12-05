import Foundation

/// Imports only the review-only Guardian report supported by the reference Web app.
enum GuardianLocalAnalysis {
    static let maxBytes = 100_000
    enum Invalid: Error { case report }

    private struct Report: Decodable {
        let format: String
        let provider: String
        let model: String
        let mode: String
        let status: String
        let body: String
    }

    static func decode(_ data: Data) throws -> String {
        guard !data.isEmpty, data.count <= maxBytes else { throw Invalid.report }
        let r = try JSONDecoder().decode(Report.self, from: data)
        guard r.format == "vekaid.local-analysis.v1", r.provider == "ollama",
              r.model == "qwen3.5:4b", r.mode == "guardian", r.status == "unreviewed",
              !r.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              r.body.utf16.count <= 12_000 else { throw Invalid.report }
        return r.body
    }

    static func read(_ url: URL) throws -> String {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values.isRegularFile == true, let size = values.fileSize,
              (1...maxBytes).contains(size) else { throw Invalid.report }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        var result = Data()
        while let chunk = try file.read(upToCount: min(16_384, maxBytes + 1 - result.count)), !chunk.isEmpty {
            result.append(chunk)
            guard result.count <= maxBytes else { throw Invalid.report }
        }
        return try decode(result)
    }
}
