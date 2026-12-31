import Foundation

enum NativeBriefingSource: String, Codable, Hashable, CaseIterable, Sendable {
    case pages, live

    var endpoint: URL {
        switch self {
        case .pages:
            return URL(string: "https://vekaid-t-engine.github.io/vekaid-app/daily-briefing.json")!
        case .live:
            return URL(string: "https://api.github.com/repos/Vekaid-T-Engine/vekaid-app/contents/daily-briefing.json?ref=briefing-live")!
        }
    }

    var label: String { self == .pages ? "GitHub Pages" : "GitHub · briefing-live" }

    static let publicationEndpoint = URL(string: "https://api.github.com/repos/Vekaid-T-Engine/vekaid-app/contents/refresh-status.json?ref=briefing-live")!

    func accepts(_ resolved: URL?) -> Bool { accepts(resolved, publication: false) }

    func accepts(_ resolved: URL?, publication: Bool) -> Bool {
        guard let resolved,
              let expected = URLComponents(url: publication ? Self.publicationEndpoint : endpoint, resolvingAgainstBaseURL: false),
              let actual = URLComponents(url: resolved, resolvingAgainstBaseURL: false) else { return false }
        return actual.scheme == "https" && actual.host == expected.host &&
            actual.percentEncodedPath == expected.percentEncodedPath &&
            actual.percentEncodedQuery == expected.percentEncodedQuery &&
            actual.port == nil && actual.fragment == nil && actual.user == nil && actual.password == nil
    }
}

enum NativeBriefingFailure: Error, Equatable, Sendable {
    case oversized, malformed, deniedOrigin, unexpectedHTTP, rateLimited, connection, cache
}

enum NativeBriefingLocation: String, Sendable { case bundle, cache, memory, network }

struct NativeBriefingSection: Decodable, Sendable {
    let heading: String
    let body: String
    var isValid: Bool { NativeBriefingEdition.validText(heading, max: 2_048) && NativeBriefingEdition.validText(body, max: 6_000) }
}

struct NativeBriefingContent: Sendable {
    let title: String
    let category: String
    let summary: String
    let sections: [NativeBriefingSection]
    let language: String

    /// Only sections backed by a real, readable source body may become reflection questions.
    var groundedSections: [NativeBriefingSection] {
        sections.filter(\.isValid)
    }

    var groundedSummary: String? {
        NativeBriefingEdition.validText(summary, max: 6_000) ? summary : nil
    }

    var hasGroundedContent: Bool {
        groundedSummary != nil || !groundedSections.isEmpty
    }
}

struct NativeBriefingTranslation: Decodable, Sendable {
    let title: String
    let category: String?
    let summary: String
    let sections: [NativeBriefingSection]?

    var isValid: Bool {
        NativeBriefingEdition.validText(title, max: 2_048) &&
        NativeBriefingEdition.validText(summary, max: 6_000) &&
        (category.map { NativeBriefingEdition.validText($0, max: 2_048) } ?? true)
    }
}

struct NativeBriefingArticle: Decodable, Sendable {
    let title, category, source, date, summary: String
    let url: URL
    let sections: [NativeBriefingSection]
    let translations: [String: NativeBriefingTranslation]
    let ids: [String]?
    let contributor: String?
    var isDot: Bool { contributor == "Dot" }
    var displaySource: String { source.replacingOccurrences(of: " · Dot", with: "") }
    var isAI: Bool {
        ["intelligence artificielle", "ia", "ai", "artificial intelligence"].contains(category.lowercased())
    }

    enum CodingKeys: String, CodingKey {
        case title, category, source, date, summary, url, sections, translations, ids, contributor
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try c.decode(String.self, forKey: .title)
        category = try c.decode(String.self, forKey: .category)
        source = try c.decode(String.self, forKey: .source)
        date = try c.decode(String.self, forKey: .date)
        summary = try c.decode(String.self, forKey: .summary)
        guard let link = URL(string: try c.decode(String.self, forKey: .url)),
              Self.isPublicReference(link) else { throw NativeBriefingFailure.malformed }
        url = link
        sections = try c.decodeIfPresent([NativeBriefingSection].self, forKey: .sections) ?? []
        // A bad translation cannot hide a valid canonical article. Decode each known locale separately.
        var complete: [String: NativeBriefingTranslation] = [:]
        if let local = try? c.nestedContainer(keyedBy: TranslationKey.self, forKey: .translations) {
            for locale in NativeBriefingEdition.localeTags where locale != "fr" {
                guard let key = TranslationKey(stringValue: locale),
                      let candidate = try? local.decode(NativeBriefingTranslation.self, forKey: key),
                      candidate.isValid else { continue }
                complete[locale] = candidate
            }
        }
        translations = complete
        ids = try c.decodeIfPresent([String].self, forKey: .ids)
        contributor = try? c.decode(String.self, forKey: .contributor)
    }

    private struct TranslationKey: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    func localized(_ locale: String) -> NativeBriefingContent {
        if let candidate = translations[locale] {
            let translatedSections = candidate.sections ?? []
            let sectionsMatch = translatedSections.count == sections.count && translatedSections.allSatisfy(\.isValid)
            if sectionsMatch {
                return NativeBriefingContent(title: candidate.title, category: candidate.category ?? category,
                                             summary: candidate.summary, sections: translatedSections, language: locale)
            }
        }
        // Never mix French paragraphs into a card advertised as fully localized.
        return NativeBriefingContent(title: title, category: category, summary: summary, sections: sections, language: "fr")
    }

    static func isPublicReference(_ url: URL) -> Bool {
        guard url.absoluteString.utf8.count <= 2_048,
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme == "https", parts.port == nil || parts.port == 443,
              parts.user == nil, parts.password == nil, let host = parts.host?.lowercased()
        else { return false }
        // Text hyperlinks are opened only by explicit user action in the OS, not fetched by the reader.
        // Reject direct IP and common local-only names in addition to scheme/credential checks.
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2, !labels.contains(where: { $0.isEmpty }), let top = labels.last,
              top.range(of: #"^[a-z][a-z0-9-]*$"#, options: .regularExpression) != nil,
              !["localhost", "local", "lan", "home", "internal", "test", "example", "invalid", "onion"].contains(top)
        else { return false }
        return labels.allSatisfy {
            $0.utf8.count <= 63 && $0.range(of: #"^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$"#,
                                           options: .regularExpression) != nil
        }
    }
}

struct NativeBriefingEdition: Decodable, Sendable {
    static let maxBytes = 1_048_576
    static let localeTags = ["fr", "en", "de", "zh-Hans", "es", "it", "pt", "ja", "ko", "ar", "ru", "hi", "tr", "vi", "nl", "id"]
    let version: Int
    let generatedAt: Date
    let items: [NativeBriefingArticle]

    // Optional publisher metadata. Older feeds may omit it or use another format.
    struct Composition: Decodable, Sendable {
        private enum Keys: String, CodingKey { case mode, newItems, carriedItems, dot }
        private enum DotKeys: String, CodingKey { case selected }
        let fresh: Int?
        let carried: Int?
        let selectedDot: Int?

        init(from decoder: Decoder) throws {
            let fields = try? decoder.container(keyedBy: Keys.self)
            let supported = (try? fields?.decode(String.self, forKey: .mode)) == "on-demand"
            fresh = supported ? (try? fields?.decode(Int.self, forKey: .newItems)) : nil
            carried = supported ? (try? fields?.decode(Int.self, forKey: .carriedItems)) : nil
            let dot = try? fields?.nestedContainer(keyedBy: DotKeys.self, forKey: .dot)
            selectedDot = supported ? (try? dot?.decode(Int.self, forKey: .selected)) : nil
        }
    }
    var engine: Composition? = nil

    var compositionCounts: (fresh: Int, carried: Int, freshDot: Int?)? {
        guard let fresh = engine?.fresh, let carried = engine?.carried,
              (0...items.count).contains(fresh), carried == items.count - fresh else { return nil }
        let selected = engine?.selectedDot
        let actual = items.prefix(fresh).filter(\.isDot).count
        return (fresh, carried, selected == actual ? selected : nil)
    }

    /// Number of fully validated articles retained in this edition.
    var verifiedArticleCount: Int { items.count }
    var isPartialEdition: Bool { items.count < 15 }

    /// Network editions must be recent. Offline copies are deliberately decoded without this
    /// bound so the last verified edition remains readable with its publication date.
    func isFreshForNetwork(source: NativeBriefingSource, now: Date) -> Bool {
        let maxAge: TimeInterval = source == .live ? 24 * 3600 : 48 * 3600
        let age = now.timeIntervalSince(generatedAt)
        return age >= -300 && age <= maxAge
    }

    static func decode(_ raw: Data, source: NativeBriefingSource, now: Date) throws -> NativeBriefingEdition {
        guard raw.count <= maxBytes else { throw NativeBriefingFailure.oversized }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { value in
            let raw = try value.singleValueContainer().decode(String.self)
            guard raw.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,9})?(Z|[+-]\d{2}:\d{2})\z"#,
                            options: .regularExpression) != nil else { throw NativeBriefingFailure.malformed }
            let fractional = ISO8601DateFormatter()
            fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            guard let date = fractional.date(from: raw) ?? ISO8601DateFormatter().date(from: raw)
            else { throw NativeBriefingFailure.malformed }
            let calendar = Calendar(identifier: .gregorian)
            let datePrefix = String(raw.prefix(10))
            guard validDay(datePrefix, calendar: calendar) else { throw NativeBriefingFailure.malformed }
            return date
        }
        let result: NativeBriefingEdition
        do { result = try decoder.decode(NativeBriefingEdition.self, from: raw) }
        catch { throw NativeBriefingFailure.malformed }
        let urls = result.items.map(\.url)
        guard result.version == 1, (1...(source == .live ? 15 : 50)).contains(result.items.count),
              result.generatedAt.timeIntervalSince(now) <= 300,
              Set(urls).count == urls.count,
              result.items.allSatisfy({ item in
                  [item.title, item.category, item.source].allSatisfy { validText($0, max: 2_048) } &&
                  validText(item.summary, max: 6_000) && validDay(item.date) &&
                  item.sections.count <= 16 && item.sections.allSatisfy(\.isValid)
              }) else { throw NativeBriefingFailure.malformed }
        if source == .live {
            let day = result.generatedAt.formatted(.iso8601.year().month().day().dateSeparator(.dash))
            let ids = result.items.flatMap { $0.ids ?? [] }
            guard Set(ids).count == ids.count,
                  result.items.allSatisfy({ $0.sections.count >= 6 && $0.date <= day &&
                      (1...32).contains($0.ids?.count ?? 0) &&
                      ($0.ids ?? []).allSatisfy { validText($0, max: 128) } })
            else { throw NativeBriefingFailure.malformed }
        }
        return result
    }

    // Foreground checks are read-only and bounded; manual reload remains immediate.
    static func shouldRefreshOnActivation(lastChecked: Date?, now: Date) -> Bool {
        guard let lastChecked else { return true }
        let elapsed = now.timeIntervalSince(lastChecked)
        // Recover after a device clock correction too.
        return elapsed < 0 || elapsed >= 15 * 60
    }

    func isCurrent(now: Date) -> Bool {
        var paris = Calendar(identifier: .gregorian)
        paris.timeZone = TimeZone(identifier: "Europe/Paris")!
        let age = now.timeIntervalSince(generatedAt)
        return (-300...86_400).contains(age) && paris.isDate(generatedAt, inSameDayAs: now)
    }

    static func locale(_ identifier: String) -> String {
        let id = identifier.replacingOccurrences(of: "_", with: "-").lowercased()
        if let exact = localeTags.first(where: { $0.lowercased() == id }) { return exact }
        let components = id.split(separator: "-")
        if components.first == "zh" {
            return components.contains(where: { ["hant", "hk", "tw", "mo"].contains($0) }) ? "fr" : "zh-Hans"
        }
        let primary = components.first.map(String.init) ?? "fr"
        return localeTags.contains(primary) ? primary : "fr"
    }

    static func validText(_ value: String, max: Int) -> Bool {
        !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && value.utf16.count <= max &&
            !value.unicodeScalars.contains {
                $0.value < 32 && ![9, 10, 13].contains($0.value) || [0x202A,0x202B,0x202D,0x202E].contains($0.value)
            }
    }

    private static func validDay(_ day: String, calendar: Calendar = Calendar(identifier: .gregorian)) -> Bool {
        guard day.range(of: #"^\d{4}-\d{2}-\d{2}\z"#, options: .regularExpression) != nil else { return false }
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1900...9999).contains(parts[0]), (1...12).contains(parts[1]),
              (1...31).contains(parts[2]),
              let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return false }
        let dc = calendar.dateComponents([.year, .month, .day], from: date)
        return dc.year == parts[0] && dc.month == parts[1] && dc.day == parts[2]
    }
}

