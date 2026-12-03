import Foundation

enum AcademyWebImport {
    static let maxBytes = 5_000_000
    static let webVersion = "23.50.1"
    static let curriculumCommit = "4ed08898fbc87f2257c5e3621ca41d09aff8dbe5"

    enum Rejection: Error, Equatable {
        case size, format, curriculum, malformed, duplicate, inconsistent, changed
    }

    struct Preview {
        let baseline: AcademyProgress
        let proposed: AcademyProgress
        let additions: [Int]
        let keptCount: Int

        var hasChanges: Bool { !additions.isEmpty }

        @discardableResult
        func commit(at target: URL) throws -> AcademyProgress {
            let current = try AcademyProgress.read(at: target)
            guard current == baseline else { throw Rejection.changed }
            // No write for an empty or already imported file.
            guard hasChanges else { return current }
            try proposed.write(at: target)
            return proposed
        }
    }

    private struct WebRow: Decodable, Equatable {
        let id: String
        let streak: Int
        let due: Int64
        let reviewedAt: String
        let correct: Bool
    }

    private struct PossibleReview: Decodable {
        let row: WebRow?
        enum CodingKeys: String, CodingKey { case id }

        init(from decoder: Decoder) throws {
            // The identical canonical Academy rows live in 'academy' and 'meta'.
            // Do not decode fields in other meta documents.
            let record = try? decoder.container(keyedBy: CodingKeys.self)
            let id = (try? record?.decode(String.self, forKey: .id)) ?? ""
            row = id.hasPrefix("academy:") ? try WebRow(from: decoder) : nil
        }
    }

    private struct Header: Decodable {
        let format: String
        let version: String
        let schemaVersion: Int
        let at: String
    }

    private struct Body: Decodable {
        let academy: [WebRow]
        let meta: [WebRow]
        enum CodingKeys: String, CodingKey { case academy, meta }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            var academyCursor = try container.nestedUnkeyedContainer(forKey: .academy)
            var metaCursor = try container.nestedUnkeyedContainer(forKey: .meta)
            guard (academyCursor.count ?? Int.max) <= 49,
                  (metaCursor.count ?? Int.max) <= 20_000 else { throw Rejection.malformed }
            var accepted: [WebRow] = []
            while !academyCursor.isAtEnd { accepted.append(try academyCursor.decode(WebRow.self)) }
            academy = accepted
            var mirrored: [WebRow] = []
            while !metaCursor.isAtEnd {
                if let row = try metaCursor.decode(PossibleReview.self).row {
                    guard mirrored.count < 49 else { throw Rejection.malformed }
                    mirrored.append(row)
                }
            }
            meta = mirrored
        }
    }

    static func plan(_ bytes: Data, current: AcademyProgress, catalogue: AcademyIndex,
                     now: Date = Date()) throws -> Preview {
        guard !bytes.isEmpty, bytes.count <= maxBytes else { throw Rejection.size }
        guard catalogue.sourceCommit == curriculumCommit, catalogue.lessonCount == 49 else {
            throw Rejection.curriculum
        }
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(Header.self, from: bytes),
              header.format == "vekaid.backup.v23", header.version == webVersion, header.schemaVersion == 2,
              let exportedAt = javascriptDate(header.at), exportedAt.timeIntervalSince(now) <= 300
        else { throw Rejection.format }
        guard let body = try? decoder.decode(Body.self, from: bytes) else { throw Rejection.malformed }
        let checked = try validated(body.academy, exportedAt: exportedAt, count: catalogue.lessonCount)
        let mirrored = body.meta
        _ = try validated(mirrored, exportedAt: exportedAt, count: catalogue.lessonCount)
        guard body.academy.sorted(by: { $0.id < $1.id }) == mirrored.sorted(by: { $0.id < $1.id })
        else { throw Rejection.inconsistent }

        var proposed = current
        var adds: [Int] = []
        for id in checked.keys.sorted() where current.reviews[id] == nil {
            if let review = checked[id] { proposed.reviews[id] = review; adds.append(id) }
        }
        return Preview(baseline: current, proposed: proposed, additions: adds, keptCount: checked.count - adds.count)
    }

    private static func validated(_ rows: [WebRow], exportedAt: Date, count: Int) throws -> [Int: AcademyReview] {
        guard rows.count <= count else { throw Rejection.malformed }
        var result: [Int: AcademyReview] = [:]
        for row in rows {
            guard row.id.hasPrefix("academy:"), let id = Int(row.id.dropFirst("academy:".count)),
                  (0..<count).contains(id), row.id == "academy:\(id)",
                  let reviewed = javascriptDate(row.reviewedAt), reviewed.timeIntervalSince(exportedAt) <= 5,
                  row.correct ? (1...1_000).contains(row.streak) : row.streak == 0,
                  (946_684_800_000...4_102_444_800_000).contains(row.due)
            else { throw Rejection.malformed }
            guard result[id] == nil else { throw Rejection.duplicate }
            // Web computes due from Date.now() immediately before constructing reviewedAt.
            let due = Date(timeIntervalSince1970: Double(row.due) / 1_000)
            let days = row.correct ? [1, 3, 7, 14, 30][min(row.streak - 1, 4)] : 0
            let observed = due.timeIntervalSince(reviewed)
            guard abs(observed - Double(days) * 86_400) <= 5 else { throw Rejection.malformed }
            result[id] = AcademyReview(streak: row.streak, due: max(due, reviewed), reviewedAt: reviewed, correct: row.correct)
        }
        return result
    }

    private static func javascriptDate(_ raw: String) -> Date? {
        guard raw.utf8.count == 24,
              raw.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z\z"#,
                        options: .regularExpression) != nil
        else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: raw), formatter.string(from: date) == raw,
              date.timeIntervalSince1970 >= 946_684_800, date.timeIntervalSince1970 < 4_102_444_800
        else { return nil }
        return date
    }

    static func readSelectedFile(_ url: URL) throws -> Data {
        guard url.isFileURL else { throw Rejection.format }
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]
        let attributes = try url.resourceValues(forKeys: keys)
        guard attributes.isRegularFile == true, attributes.isSymbolicLink != true,
              let size = attributes.fileSize, (1...maxBytes).contains(size)
        else { throw Rejection.size }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var bytes = Data()
        while bytes.count <= maxBytes {
            let requested = min(65536, maxBytes + 1 - bytes.count)
            guard let chunk = try handle.read(upToCount: requested), !chunk.isEmpty else { break }
            bytes.append(chunk)
        }
        guard !bytes.isEmpty, bytes.count <= maxBytes else { throw Rejection.size }
        return bytes
    }
}
