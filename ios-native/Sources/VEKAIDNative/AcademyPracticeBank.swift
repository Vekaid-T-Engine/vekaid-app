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

    /// Educational topic recommendations, not an official exam blueprint.
    static func relatedDomains(for item: AcademyCertification) -> Set<String> {
        let routes: [String: Set<String>] = [
            "dp700": ["data", "database", "data-engineering", "cloud", "azure"],
            "ad": ["support", "windows-server", "identity", "networking"],
            "oci": ["cloud", "oci", "identity"],
            "oci-architect": ["oci", "cloud", "net-advanced", "virtual", "sre", "cloud-security"],
            "oci-ai": ["oci", "ai", "ml", "agents"],
            "oci-agent": ["oci", "ai", "agents", "security-engineering"],
            "cisco-intro": ["security", "networking", "identity", "grc"],
            "cisco-net": ["networking", "net-advanced"],
            "cisco-packet": ["networking", "net-advanced"],
            "cisco-defense": ["security", "security-ops", "security-engineering", "networking"],
            "cisco-devices": ["support", "hardware", "endpoint", "mobile"],
            "ibm-cyber": ["security", "security-ops", "identity", "grc"],
            "ibm-ai": ["ai", "ml", "agents"],
            "claude101": ["ai", "agents", "security-engineering"],
            "claudecode101": ["ai", "agents", "programming", "devops", "cicd"],
            "claudeaction": ["agents", "programming", "devops", "cicd", "software-design"],
            "claudeplatform": ["ai", "agents", "web", "security-engineering"],
            "aifluency": ["ai", "agents", "grc"],
            "mcp": ["agents", "python", "web", "security-engineering"],
            "claudeapi": ["ai", "agents", "python", "web"],
            "kaggle": ["python", "ml", "data", "data-engineering"],
            "anssi": ["security", "identity", "grc", "security-ops"],
            "fortinet": ["security", "networking", "net-advanced", "security-ops"],
            "github": ["devops", "cicd", "software-design"],
            "thm": ["security", "security-ops", "linux", "networking", "web"],
            "gandalf": ["ai", "agents", "security-engineering"],
            "stanford": ["programming", "python", "software-design"],
            "openclassrooms": ["security", "identity", "grc", "security-ops"],
            "aws": ["cloud", "aws", "identity", "cloud-security", "sre"],
            "az900": ["cloud", "azure", "cloud-security", "identity"],
            "sc900": ["security", "identity", "cloud-security", "grc"],
            "ccst": ["networking", "net-advanced", "support", "hardware"],
            "lfcs": ["linux", "linux-advanced", "automation", "networking", "virtual"],
            "isc2": ["security", "security-ops", "identity", "grc", "networking"],
            "azure-network": ["azure", "networking", "net-advanced", "cloud-security"],
            "fcc-web": ["web", "accessibility", "programming"],
            "cisco-network-security": ["networking", "net-advanced", "security", "security-ops"],
            "windows-server": ["support", "windows-server", "identity", "virtual", "automation"],
            "az802-training": ["support", "windows-server", "identity", "virtual", "azure", "automation"]
        ]
        return routes[item.id] ?? relatedDomains(query: item.query)
    }

    static func careerDomains(_ id: Int) -> Set<String> {
        switch id {
        case 0: return ["support", "hardware", "itsm", "endpoint", "networking", "windows-server"]
        case 1: return ["networking", "net-advanced", "windows-server", "linux", "linux-advanced", "virtual", "automation"]
        case 2: return ["cloud", "aws", "azure", "oci", "devops", "containers", "cicd", "sre", "automation"]
        case 3: return ["cloud-security", "identity", "security-engineering", "containers", "cicd", "grc"]
        case 4: return ["security", "security-ops", "security-engineering", "identity", "grc", "net-advanced"]
        default: return []
        }
    }

    static func sessionSize(minutes: Int) -> Int {
        switch minutes {
        case 5: 2
        case 30: 10
        default: 5
        }
    }

    /// The order is editorial and independent of the order of the JSON packs.
    static func recommended(for profile: NativeLearnerProfile, in domains: [AcademyPracticeDomain]) -> [AcademyPracticeDomain] {
        profile.practiceDomainIDs.compactMap { id in domains.first { $0.id == id } }
    }

    /// The onboarding topic is an explicit preference, not an inferred profession.
    /// Keep the role workshops available and never synthesize a missing catalogue domain.
    static func personalizedDomains(profile: NativeLearnerProfile?, interest: String,
                                    in domains: [AcademyPracticeDomain]) -> [AcademyPracticeDomain] {
        let topic: [String]
        switch interest {
        case "security": topic = ["security", "identity", "security-ops", "grc"]
        case "ai": topic = ["ai", "ml", "agents", "python"]
        case "dev": topic = ["programming", "software-design", "web", "python"]
        case "systems": topic = ["networking", "linux", "windows-server", "support"]
        case "cloud": topic = ["cloud", "containers", "devops", "cicd", "sre"]
        case "data": topic = ["data", "database", "data-engineering", "ml"]
        case "mobile": topic = ["mobile", "software-design", "accessibility", "programming"]
        default: topic = []
        }
        var seen = Set<String>()
        return (topic + (profile?.practiceDomainIDs ?? []))
            .filter { seen.insert($0).inserted }
            .compactMap { id in domains.first { $0.id == id } }
    }

    /// Leave the historic session-size contract unchanged for manual practice.
    /// Apply the onboarding's time and experience choices to recommended sessions.
    static func personalizedSessionSize(minutes: Int, level: String) -> Int {
        let capacity = minutes == 10 ? 3 : sessionSize(minutes: minutes)
        return level == "new" ? min(capacity, 3) : capacity
    }

    /// An empty selection preserves the complete quiz, including the 49 original lessons.
    static func quizPool(core: [AcademyLesson], domains: [AcademyPracticeDomain],
                         selected: Set<String>) -> [AcademyLesson] {
        if selected.isEmpty { return core + domains.flatMap(\.questions) }
        return domains.filter { selected.contains($0.id) }.flatMap(\.questions)
    }

    /// Interleave topics; prioritize unseen material, then due reviews, then older reviews.
    /// No duplicate IDs, no external requests, and a deterministic rotation as new work is saved.
    static func mixed(lessons: [AcademyLesson], progress: AcademyProgress, limit: Int,
                      now: Date = Date()) -> [AcademyLesson] {
        guard limit > 0 else { return [] }
        var seen = Set<Int>()
        let unique = lessons.filter { seen.insert($0.id).inserted }
        var topicSeen = Set<String>()
        let topics = unique.map(\.topic).filter { topicSeen.insert($0).inserted }
        guard !topics.isEmpty else { return [] }
        let offset = progress.reviews.count % topics.count
        let rotated = Array(topics[offset...]) + Array(topics[..<offset])
        func rank(_ lesson: AcademyLesson) -> Int {
            guard let review = progress.reviews[lesson.id] else { return 0 }
            return review.due <= now ? 1 : 2
        }
        var result: [AcademyLesson] = []
        for priority in 0...2 {
            let grouped = Dictionary(grouping: unique.filter { rank($0) == priority }, by: \.topic)
            let buckets = rotated.map { topic in
                (grouped[topic] ?? []).sorted {
                    let a = progress.reviews[$0.id]?.reviewedAt ?? .distantPast
                    let b = progress.reviews[$1.id]?.reviewedAt ?? .distantPast
                    return a == b ? $0.id < $1.id : a < b
                }
            }
            let longest = buckets.map(\.count).max() ?? 0
            for row in 0..<longest {
                for bucket in buckets where row < bucket.count {
                    result.append(bucket[row])
                    if result.count == limit { return result }
                }
            }
        }
        return result
    }

    static func domains(locale: String) throws -> [AcademyPracticeDomain] {
        guard let url = Bundle.module.url(forResource: "Academy-practice-v1", withExtension: "json") else {
            throw AcademyDataError.missingResource
        }
        let pack = try JSONDecoder().decode(Pack.self, from: Data(contentsOf: url))
        guard let expansionURL = Bundle.module.url(forResource: "Academy-practice-v2", withExtension: "json") else {
            throw AcademyDataError.missingResource
        }
        let expansion = try JSONDecoder().decode(Pack.self, from: Data(contentsOf: expansionURL))
        guard pack.schema == 1, expansion.schema == 1,
              let originalFR = pack.languages["fr"], let originalEN = pack.languages["en"],
              let extraFR = expansion.languages["fr"], let extraEN = expansion.languages["en"],
              !originalFR.isEmpty, !extraFR.isEmpty else { throw AcademyDataError.unexpectedSchema }
        let french = originalFR + extraFR
        let english = originalEN + extraEN
        for domains in [french, english] {
            let ids = domains.flatMap { $0.questions.map(\.id) }
            guard Set(domains.map(\.id)).count == domains.count,
                  Set(ids).count == ids.count, ids.count <= 951,
                  Set(domains.flatMap(\.questions).map { $0.question.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }).count == ids.count,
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
