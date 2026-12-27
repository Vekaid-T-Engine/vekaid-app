import Foundation

struct AcademyPracticeDomain: Decodable, Identifiable {
    let id: String
    let labelKey: String
    let questions: [AcademyLesson]
    func title(_ language: AcademyLanguage) -> String {
        id == "networking" ? language.text(labelKey) : (questions.first?.topic ?? labelKey)
    }
}

/// Additional offline questions, deliberately separate from the 49 pinned web lessons.
/// The native progress file supports these IDs already; old backups and web imports
/// remain compatible. Enforce stable identity across translations before exposing content.
enum AcademyPracticeBank {
    private struct Pack: Decodable {
        let schema: Int
        let languages: [String: [AcademyPracticeDomain]]
    }

    static func relatedDomains(query: String) -> Set<String> {
        switch query {
        case "Active Directory", "Windows": return ["support"]
        case "Cloud", "AWS", "Azure": return ["cloud"]
        case "IA": return ["ai"]
        case "Sécurité", "IBM Cyber", "Sécurité Microsoft": return ["security"]
        case "DNS", "Réseaux", "Réseaux Cisco": return ["networking"]
        case "Git": return ["devops"]
        case "Microsoft Fabric": return ["data"]
        case "Linux": return ["linux"]
        case "Python", "HTML": return ["programming"]
        default: return []
        }
    }

    static func domains(locale: String) throws -> [AcademyPracticeDomain] {
        guard let url = Bundle.module.url(forResource: "Academy-practice-v1", withExtension: "json") else {
            throw AcademyDataError.missingResource
        }
        let pack = try JSONDecoder().decode(Pack.self, from: Data(contentsOf: url))
        guard pack.schema == 1, let french = pack.languages["fr"], !french.isEmpty,
              let english = pack.languages["en"] else { throw AcademyDataError.unexpectedSchema }
        for domains in [french, english] {
            let ids = domains.flatMap { $0.questions.map(\.id) }
            guard Set(domains.map(\.id)).count == domains.count,
                  Set(ids).count == ids.count, ids.count <= 951,
                  domains.allSatisfy({ domain in
                      !domain.id.isEmpty && !domain.labelKey.isEmpty && domain.questions.count >= 8 &&
                      Set(domain.questions.map { $0.question.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }).count == domain.questions.count &&
                      domain.questions.allSatisfy({ (1_000..<10_000).contains($0.id) &&
                          !$0.title.isEmpty && !$0.question.isEmpty && !$0.correct.isEmpty &&
                          !$0.incorrect.isEmpty && $0.correct != $0.incorrect &&
                          !$0.explanation.isEmpty && !$0.practice.isEmpty &&
                          $0.source == "native-practice" && $0.reference == nil })
                  }) else { throw AcademyDataError.unexpectedSchema }
        }
        guard french.map(\.id) == english.map(\.id),
              zip(french, english).allSatisfy({ $0.0.labelKey == $0.1.labelKey && $0.0.questions.map(\.id) == $0.1.questions.map(\.id) })
        else { throw AcademyDataError.unexpectedSchema }
        return locale == "en" ? english : french
    }
}
