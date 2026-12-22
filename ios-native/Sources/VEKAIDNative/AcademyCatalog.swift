import Foundation

struct AcademyLesson: Codable, Identifiable {
    let id: Int
    let topic, title, explanation, question, correct, incorrect, practice: String
    let reference: URL?
    let source: String
    let searchTerms: [String]
}

struct AcademyCareer: Decodable, Identifiable {
    let id: Int
    let name, skills, practice, query: String
}

/// Ordered links to the existing Academy corpus (stable web release lesson IDs).
/// A path is an editorial selection, not an additional course or qualification.
enum AcademyCareerCurriculum {
    private static let lessonIDs: [Int: [Int]] = [
        0: [0, 2, 33, 34, 15],             // support, access, Linux services, evidence
        1: [1, 28, 29, 30, 0],              // trust boundaries, IP, DNS, transport, diagnosis
        2: [3, 8, 19, 20, 9, 48],           // review, release/rollback, cloud services and reliability
        3: [5, 7, 9, 24, 26, 8],            // authn/authz, secrets, IAM, MFA, safe releases
        4: [31, 25, 16, 27, 32, 15]         // CIA, Zero Trust, privacy, detection, incident response
    ]

    static func lessons(for career: AcademyCareer, in language: AcademyLanguage) -> [AcademyLesson] {
        let index = Dictionary(grouping: language.lessons, by: \.id)
        return (lessonIDs[career.id] ?? []).compactMap { index[$0]?.first }
    }
}

struct AcademyCertification: Decodable, Identifiable {
    let id, name, type, domain: String
    let priority: Int
    let url: URL
    let note, query, linkKind: String
    let preparationURL, studyGuideURL: URL?
}

/// Match a preparatory topic to stable lesson IDs, never a search in the currently selected language.
enum AcademyCertificationPractice {
    static func lessons(for item: AcademyCertification, in language: AcademyLanguage) -> [AcademyLesson] {
        let ids: [Int]
        switch item.query {
        case "Active Directory": ids = [5, 0, 29]
        case "Cloud": ids = [9, 19, 20, 21, 22]
        case "IA": ids = [13, 14, 16]
        case "Sécurité": ids = [5, 6, 7, 31, 32]
        case "DNS": ids = [29, 28, 30, 1]
        case "Réseaux", "Réseaux Cisco": ids = [28, 29, 30, 1]
        case "Windows": ids = [0, 5, 29]
        case "IBM Cyber": ids = [31, 32]
        case "Git": ids = [3, 8, 15]
        case "AWS": ids = [19, 20, 21]
        case "Azure": ids = [22, 23, 24, 9]
        case "Microsoft Fabric": ids = [35, 41, 45, 48]
        case "Sécurité Microsoft": ids = [25, 26, 27, 24]
        case "Linux": ids = [33, 34, 2]
        // The current reference does not include dedicated Python or HTML lessons.
        default: ids = []
        }
        let byID = Dictionary(grouping: language.lessons, by: \.id)
        return ids.compactMap { byID[$0]?.first }
    }
}

struct AcademyIndex: Decodable {
    let schema: Int
    let sourceCommit: String
    let locales: [String]
    let lessonCount: Int
    let careers: [AcademyCareer]
    let certifications: [AcademyCertification]
    let certificationChecked: String
}

struct AcademyLanguage: Decodable {
    let locale: String
    let lessons: [AcademyLesson]
    let ui: [String: String]
    let fallbackUI: [String]

    func text(_ key: String) -> String {
        if let value = ui[key], value != key { return value }
        // The pinned web data leaves this label in French here: use the native translation.
        return AcademyNativeLabels.text(key, locale: locale) ?? ui[key] ?? key
    }

    // Native label for the official exam guide. Kept separate from the pinned web UI.
    var officialExamGuide: String { Self.examGuideLabels[locale] ?? "Official exam guide" }

    private static let examGuideLabels = [
        "fr": "Guide officiel de l’examen", "en": "Official exam guide", "ar": "دليل الاختبار الرسمي",
        "de": "Offizieller Prüfungsleitfaden", "es": "Guía oficial del examen",
        "hi": "आधिकारिक परीक्षा मार्गदर्शिका", "id": "Panduan ujian resmi",
        "it": "Guida ufficiale all’esame", "ja": "公式試験ガイド", "ko": "공식 시험 가이드",
        "nl": "Officiële examengids", "pt": "Guia oficial do exame", "ru": "Официальное руководство по экзамену",
        "tr": "Resmî sınav kılavuzu", "vi": "Hướng dẫn thi chính thức", "zh-Hans": "官方考试指南"
    ]
    static var officialExamGuideLocales: Set<String> { Set(examGuideLabels.keys) }


    func label(_ key: String, numbers: [Int]) -> String {
        var rest = text(key)
        var output = ""
        for value in numbers {
            guard let match = rest.range(of: "{n}") else { break }
            output += rest[..<match.lowerBound]
            output += value.formatted(.number.locale(Locale(identifier: locale)))
            rest.removeSubrange(..<match.upperBound)
        }
        return output + rest
    }

    func results(_ query: String) -> [AcademyLesson] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return lessons }
        return lessons.filter {
            matches(query, in: [$0.topic, $0.title, $0.explanation, $0.question, $0.correct,
                               $0.incorrect, $0.practice] + $0.searchTerms)
        }
    }

    func matches(_ query: String, in fields: [String]) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return true }
        return fields.contains {
            $0.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                     locale: Locale(identifier: locale)) != nil
        }
    }
}

enum AcademyDataError: Error { case missingResource, unexpectedSchema }

enum AcademyCatalog {
    private static func read<T: Decodable>(_ resource: String, as type: T.Type) throws -> T {
        guard let url = Bundle.module.url(forResource: resource, withExtension: "json") else {
            throw AcademyDataError.missingResource
        }
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }

    static func index() throws -> AcademyIndex {
        let value = try read("Academy-index", as: AcademyIndex.self)
        guard value.schema == 1, value.lessonCount > 0, Set(value.locales).count == 16,
              value.locales.contains("fr"), Set(value.certifications.map(\.id)).count == value.certifications.count,
              value.certifications.allSatisfy({ item in
                  isPublicDocumentation(item.url) &&
                  [item.preparationURL, item.studyGuideURL].compactMap { $0 }.allSatisfy(isPublicDocumentation)
              })
        else { throw AcademyDataError.unexpectedSchema }
        return value
    }

    static func preferredLocale(_ identifier: String, supported: [String]) -> String {
        let tag = identifier.replacingOccurrences(of: "_", with: "-")
        if let match = supported.first(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) { return match }
        let components = tag.lowercased().split(separator: "-")
        if components.first == "zh" {
            if components.contains("hant") || components.contains("tw") || components.contains("hk") ||
                components.contains("mo") { return "fr" }
            return "zh-Hans"
        }
        if let primary = components.first, supported.contains(String(primary)) { return String(primary) }
        return "fr"
    }

    static func language(_ code: String, index: AcademyIndex) throws -> AcademyLanguage {
        guard index.locales.contains(code) else { throw AcademyDataError.unexpectedSchema }
        let value = try read("Academy-\(code)", as: AcademyLanguage.self)
        guard value.locale == code, value.lessons.map(\.id) == Array(0..<index.lessonCount),
              value.lessons.allSatisfy({ $0.correct != $0.incorrect && ($0.reference.map(isPublicDocumentation) ?? true) })
        else { throw AcademyDataError.unexpectedSchema }
        return value
    }

    private static func isPublicDocumentation(_ url: URL) -> Bool {
        url.scheme == "https" && url.host != nil && url.user == nil && url.password == nil
    }
}
