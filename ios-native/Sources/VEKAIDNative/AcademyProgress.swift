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
    // A restart resets the daily counter, not spaced-repetition or certification history.
    var dailyResetAt: Date?
    // Optional on-disk field: absent in all older progress-v1 files and independent of grading.
    var dailyCheckpoint: AcademyDailyCheckpoint?

    init(schema: Int = 1, reviews: [Int: AcademyReview] = [:],
         certifications: [String: AcademyCertificationStatus] = [:]) {
        self.schema = schema
        self.reviews = reviews
        self.certifications = certifications
        self.dailyResetAt = nil
        self.dailyCheckpoint = nil
    }

    func due(in lessons: [AcademyLesson], now: Date = Date()) -> [AcademyLesson] {
        lessons.filter { (reviews[$0.id]?.due ?? .distantPast) <= now }
    }

    func dailyStart(now: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: now)
        guard let reset = dailyResetAt, reset >= start, reset <= now else { return start }
        return reset
    }

    func studiedToday(in lessons: [AcademyLesson], now: Date, calendar: Calendar = .current) -> [AcademyLesson] {
        let start = dailyStart(now: now, calendar: calendar)
        return lessons.filter {
            guard let date = reviews[$0.id]?.reviewedAt else { return false }
            // The reset instant belongs to the old session, even on a coarse clock.
            return date >= start && date <= now && date != dailyResetAt
        }
    }

    func dailyQueue(in lessons: [AcademyLesson], now: Date, calendar: Calendar = .current) -> [AcademyLesson] {
        let done = Set(studiedToday(in: lessons, now: now, calendar: calendar).map(\.id))
        let remaining = lessons.filter { !done.contains($0.id) }
        if let reset = dailyResetAt, reset >= calendar.startOfDay(for: now), reset <= now { return remaining }
        let due = due(in: remaining, now: now)
        return due.isEmpty ? remaining : due
    }

    /// Prioritize due mistakes, then role-specific due cards, then other due cards.
    /// Existing binary grading, review intervals, history and certifications are unchanged.
    func adaptiveDailyQueue(in lessons: [AcademyLesson], preferredIDs: [Int], now: Date,
                            calendar: Calendar = .current) -> [AcademyLesson] {
        let pending = dailyQueue(in: lessons, now: now, calendar: calendar)
        let preferred = Set(preferredIDs)
        let mistakes = pending.filter { reviews[$0.id]?.correct == false }
            .sorted { (reviews[$0.id]?.due ?? .distantPast) < (reviews[$1.id]?.due ?? .distantPast) }
        let mistakeIDs = Set(mistakes.map(\.id))
        let others = pending.filter { !mistakeIDs.contains($0.id) }
        var seen = Set<Int>()
        let roleCards = preferredIDs.filter { seen.insert($0).inserted }.compactMap { id in others.first { $0.id == id } }
        let remaining = others.filter { !preferred.contains($0.id) }
        return mistakes + roleCards + remaining
    }

    mutating func restartDaily(now: Date) { dailyResetAt = now; dailyCheckpoint = nil }

    static func url() throws -> URL {
        try NativeAccounts.personalFolder("VEKAIDAcademy")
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
        guard schema == 1, dailyResetAt?.timeIntervalSinceReferenceDate.isFinite != false,
              dailyCheckpoint?.valid != false, reviews.count <= 1_000, certifications.count <= 1_000,
              reviews.allSatisfy({ (0..<10_000).contains($0.key) && (0...1_000).contains($0.value.streak)
                  && $0.value.reviewedAt.timeIntervalSinceReferenceDate.isFinite
                  && $0.value.due.timeIntervalSinceReferenceDate.isFinite && $0.value.due >= $0.value.reviewedAt }),
              certifications.keys.allSatisfy({ !$0.isEmpty && $0.utf8.count <= 96 })
        else { throw AcademyDataError.unexpectedSchema }
    }
}
