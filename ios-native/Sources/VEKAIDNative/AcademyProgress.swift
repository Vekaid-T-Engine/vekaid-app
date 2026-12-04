import Foundation

struct AcademyReview: Codable, Equatable {
    let streak: Int
    let due: Date
    let reviewedAt: Date
    let correct: Bool

    static func answer(correct: Bool, prior: AcademyReview?, now: Date) -> AcademyReview {
        let streak = correct ? min((prior?.streak ?? 0), 999) + 1 : 0
        let days = correct ? [1, 3, 7, 14, 30][min(streak - 1, 4)] : 0
        return AcademyReview(streak: streak, due: now.addingTimeInterval(Double(days) * 86_400),
                             reviewedAt: now, correct: correct)
    }
}

enum AcademyCertificationStatus: String, Codable, CaseIterable {
    case todo, doing, done

    var label: String {
        switch self {
        case .todo: return "À faire"
        case .doing: return "En cours"
        case .done: return "Terminé (déclaré)"
        }
    }
}

struct AcademyProgress: Codable, Equatable {
    let schema: Int
    var reviews: [Int: AcademyReview]
    var certifications: [String: AcademyCertificationStatus]

    init(schema: Int = 1, reviews: [Int: AcademyReview] = [:],
         certifications: [String: AcademyCertificationStatus] = [:]) {
        self.schema = schema
        self.reviews = reviews
        self.certifications = certifications
    }

    func due(in lessons: [AcademyLesson], now: Date = Date()) -> [AcademyLesson] {
        lessons.filter { (reviews[$0.id]?.due ?? .distantPast) <= now }
    }

    static func url() throws -> URL {
        try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: true)
            .appendingPathComponent("VEKAIDAcademy", isDirectory: true)
            .appendingPathComponent("progress-v1.json")
    }

    static func read(at url: URL) throws -> AcademyProgress {
        let limit = 256 * 1024
        let raw: Data
        do {
            // Query the path fresh after atomic replacement; a reused URL can cache resource values on iOS.
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            guard attrs[.type] as? FileAttributeType == .typeRegular,
                  let size = (attrs[.size] as? NSNumber)?.intValue,
                  (1...limit).contains(size) else { throw AcademyDataError.unexpectedSchema }
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            var buffer = Data()
            while buffer.count <= limit {
                guard let chunk = try file.read(upToCount: min(65_536, limit + 1 - buffer.count)),
                      !chunk.isEmpty else { break }
                buffer.append(chunk)
            }
            raw = buffer
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return AcademyProgress()
        }
        guard (1...limit).contains(raw.count) else { throw AcademyDataError.unexpectedSchema }
        let decoded = try JSONDecoder().decode(AcademyProgress.self, from: raw)
        try decoded.validate()
        return decoded
    }

    func write(at url: URL) throws {
        try validate()
        let encoder = JSONEncoder()
        let data = try encoder.encode(self)
        guard data.count <= 256 * 1024 else { throw AcademyDataError.unexpectedSchema }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: [.atomic])
        #endif
    }

    private func validate() throws {
        guard schema == 1, reviews.count <= 1_000, certifications.count <= 1_000,
              reviews.allSatisfy({ (0..<10_000).contains($0.key) && (0...1_000).contains($0.value.streak)
                  && $0.value.reviewedAt.timeIntervalSinceReferenceDate.isFinite
                  && $0.value.due.timeIntervalSinceReferenceDate.isFinite && $0.value.due >= $0.value.reviewedAt }),
              certifications.keys.allSatisfy({ !$0.isEmpty && $0.utf8.count <= 96 })
        else { throw AcademyDataError.unexpectedSchema }
    }
}
