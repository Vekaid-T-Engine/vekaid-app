import SwiftUI

/// A temporary in-memory lookup across existing account-local stores. No new persistent index.
struct NativeUnifiedSearchView: View {
    let language: NativeShellLocale
    let missions: [Mission]
    var saveMission: ((Mission, Mission) -> Bool)? = nil
    @State private var reader = NativeBriefingRepository()
    @State private var items: [Hit] = []
    @State private var query = ""
    @State private var filter: Module?
    @State private var loading = true
    @State private var unavailable: [Module] = []
    @State private var dateRange: DateRange = .all
    @AppStorage(NativeAccounts.storageKey("vekaid.native.searchHistoryEnabled.v1")) private var historyEnabled = false
    @AppStorage(NativeAccounts.storageKey("vekaid.native.searchHistory.v1")) private var historyData = Data()

    private enum DateRange: Int, CaseIterable, Identifiable {
        case all = 0, today = 1, week = 7, month = 30
        var id: Int { rawValue }
        func title(_ fr: Bool) -> String {
            switch self {
            case .all: return fr ? "Toutes les dates" : "Any date"
            case .today: return fr ? "Aujourd’hui" : "Today"
            case .week: return fr ? "7 derniers jours" : "Last 7 days"
            case .month: return fr ? "30 derniers jours" : "Last 30 days"
            }
        }
    }
    private var history: [String] {
        guard historyEnabled, let decoded = try? JSONDecoder().decode([String].self, from: historyData),
              decoded.count <= 12, decoded.allSatisfy({ $0.count <= 120 }) else { return [] }
        return decoded
    }
    private func remember() {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard historyEnabled, !term.isEmpty, term.count <= 120 else { return }
        let next = [term] + history.filter { $0 != term }
        if let bytes = try? JSONEncoder().encode(Array(next.prefix(12))) { historyData = bytes }
    }
    private func parseDate(_ value: String?) -> Date? {
        guard let value, !value.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: value) { return date }
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: value) { return date }
        guard value.count == 10 else { return nil }
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = Calendar(identifier: .gregorian)
        format.dateFormat = "yyyy-MM-dd"
        return format.date(from: value)
    }

    private enum Module: String, CaseIterable, Identifiable {
        case briefing, notes, academy, missions, evidence
        var id: String { rawValue }
        func title(_ fr: Bool) -> String {
            switch self {
            case .briefing: return fr ? "Veille" : "Briefing"
            case .notes: return "Workspace"
            case .academy: return "Academy"
            case .missions: return "Missions"
            case .evidence: return fr ? "Preuves" : "Evidence"
            }
        }
        var icon: String {
            switch self {
            case .briefing: return "newspaper"
            case .notes: return "note.text"
            case .academy: return "graduationcap"
            case .missions: return "checklist"
            case .evidence: return "doc.text"
            }
        }
    }

    private struct Hit: Identifiable {
        let id: String
        let module: Module
        let title: String
        let body: String
        let source: String
        var date: String? = nil
        var article: NativeBriefingArticle? = nil
        var workspaceEntry: NativeWorkspace.Entry? = nil
        var workspaceGroup: NativeWorkspace.Group? = nil
        var lessonID: Int? = nil
        var missionID: UUID? = nil
        var evidenceID: String? = nil
    }

    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ a: String, _ b: String) -> String { fr ? a : b }
    private var visible: [Hit] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return [] }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lower = calendar.date(byAdding: .day, value: 1 - dateRange.rawValue, to: today) ?? today
        let upper = calendar.date(byAdding: .day, value: 1, to: today) ?? Date()
        return Array(items.lazy.filter { item in
            guard (filter == nil || item.module == filter),
                  [item.title, item.body, item.source].contains(where: { $0.localizedStandardContains(term) }) else { return false }
            guard dateRange != .all else { return true }
            guard let date = parseDate(item.date) else { return false }
            return date >= lower && date < upper
        }.prefix(100))
    }

    /// Center the preview on the matching text rather than always clipping the first lines.
    private func excerpt(_ item: Hit) -> String {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = item.body
        guard !term.isEmpty, let match = body.localizedStandardRange(of: term) else { return String(body.prefix(180)) }
        let start = body.index(match.lowerBound, offsetBy: -55, limitedBy: body.startIndex) ?? body.startIndex
        let end = body.index(match.upperBound, offsetBy: 110, limitedBy: body.endIndex) ?? body.endIndex
        return (start == body.startIndex ? "" : "…") + String(body[start..<end]) + (end == body.endIndex ? "" : "…")
    }

    private func highlighted(_ value: String) -> Text {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty, let match = value.localizedStandardRange(of: term) else { return Text(verbatim: value) }
        return Text(verbatim: String(value[..<match.lowerBound]))
            + Text(verbatim: String(value[match])).bold().underline()
            + Text(verbatim: String(value[match.upperBound...]))
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Picker(tr("Module", "Module"), selection: $filter) {
                    Text(tr("Tous", "All")).tag(Module?.none)
                    ForEach(Module.allCases) { module in Text(module.title(fr)).tag(Optional(module)) }
                }
                Picker(tr("Date", "Date"), selection: $dateRange) {
                    ForEach(DateRange.allCases) { range in Text(range.title(fr)).tag(range) }
                }
                if dateRange != .all {
                    Text(tr("Les éléments sans date sont exclus.", "Undated items are excluded.")).font(.caption).foregroundStyle(.secondary)
                }
                Toggle(tr("Conserver mes recherches sur cet appareil", "Keep my searches on this device"), isOn: $historyEnabled)
                if historyEnabled && !history.isEmpty {
                    DisclosureGroup(tr("Recherches récentes", "Recent searches")) {
                        ForEach(history, id: \.self) { term in
                            Button { query = term; dateRange = .all } label: { Label(term, systemImage: "clock.arrow.circlepath") }
                        }
                        Button(tr("Effacer l’historique", "Clear history"), role: .destructive) { historyData = Data() }
                    }
                }
                if loading { ProgressView() }
                if !unavailable.isEmpty {
                    Text(tr("Données indisponibles : ", "Unavailable data: ") + unavailable.map { $0.title(fr) }.joined(separator: ", "))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if query.isEmpty {
                    Text(tr("Recherche dans tes données locales.", "Search your local data.")).foregroundStyle(.secondary)
                } else if visible.isEmpty && !loading {
                    Text(tr("Aucun résultat", "No results")).foregroundStyle(.secondary)
                }
            }
            ForEach(visible) { item in
                NavigationLink {
                    destination(for: item)
                        .onAppear { remember() }
                } label: {
                    resultLabel(item)
                }
            }
        }
        .searchable(text: $query, prompt: Text(tr("Rechercher partout", "Search everywhere")))
        .onSubmit(of: .search) { remember() }
        .onChange(of: historyEnabled) { enabled in if !enabled { historyData = Data() } }
        .navigationTitle(tr("Recherche locale", "Local search"))
        .task { await load() }
        .refreshable { await load() }
    }

    private func resultLabel(_ item: Hit) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(item.module.title(fr), systemImage: item.module.icon)
                .font(.caption).foregroundStyle(.secondary)
            highlighted(item.title).font(.headline)
            highlighted(excerpt(item)).font(.subheadline).lineLimit(3)
            Text(verbatim: item.source + (item.date.map { " · " + $0 } ?? ""))
                .font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
    }

    // Type erase the independent destinations to keep the SwiftUI compiler from
    // constructing one enormous nested generic NavigationLink expression.
    private func destination(for item: Hit) -> AnyView {
        if let article = item.article {
            return AnyView(NativeBriefingDetail(article: article, content: article.localized(language.identifier),
                linkLabel: tr("Source", "Source"), controlLanguage: language.identifier))
        }
        if let entry = item.workspaceEntry, let group = item.workspaceGroup {
            return AnyView(NativeWorkspaceView(language: language, missions: missions, saveMission: saveMission,
                target: entry, targetGroup: group))
        }
        if let lessonID = item.lessonID {
            return AnyView(AcademyView(targetLessonID: lessonID))
        }
        if let evidenceID = item.evidenceID {
            return AnyView(NativeSkillEvidenceView(language: language, targetRecordID: evidenceID))
        }
        if let missionID = item.missionID, let mission = missions.first(where: { $0.id == missionID }), let saveMission {
            return AnyView(NativeMissionEditor(mission: mission, language: language) { updated in
                saveMission(mission, updated)
            })
        }
        return AnyView(fallbackDetail(item))
    }

    private func fallbackDetail(_ item: Hit) -> some View {
        let reference = item.source + (item.date.map { " · " + $0 } ?? "")
        let citation = [item.title, item.source, item.date ?? "", String(item.body.prefix(280))].joined(separator: "\n")
        return VEKAIDSignatureList(editorial: true) {
            Section {
                Text(verbatim: item.body).textSelection(.enabled)
                Text(verbatim: reference).font(.footnote).foregroundStyle(.secondary)
                ShareLink(item: citation) {
                    Label(tr("Citer", "Cite"), systemImage: "square.and.arrow.up")
                }
            }
            if item.module == .notes {
                NavigationLink(tr("Ouvrir Workspace", "Open Workspace")) { NativeWorkspaceView(language: language) }
            } else if item.module == .evidence {
                NavigationLink(tr("Ouvrir les preuves", "Open evidence")) { NativeSkillEvidenceView(language: language) }
            } else if item.module == .academy {
                NavigationLink(tr("Ouvrir Academy", "Open Academy")) { AcademyView() }
            }
        }.navigationTitle(item.title)
    }

    @MainActor private func load() async {
        loading = true
        defer { loading = false }
        var result: [Hit] = []
        var missing: [Module] = []
        if let edition = await reader.offline() {
            for article in edition.edition.items {
                let content = article.localized(language.identifier)
                result.append(Hit(id: "briefing-" + article.url.absoluteString, module: .briefing, title: content.title,
                                  body: content.summary + "\n" + content.sections.map(\.body).joined(separator: "\n"),
                                  source: article.url.absoluteString, date: article.date, article: article))
            }
        } else { missing.append(.briefing) }
        do {
            let workspace = try NativeWorkspaceStore.defaultStore().load()
            for group in NativeWorkspace.Group.allCases {
                for entry in workspace[group] {
                    result.append(Hit(id: "workspace-" + group.rawValue + "-" + entry.id, module: .notes,
                                      title: entry.title, body: entry.body, source: group.rawValue, date: entry.date,
                                      workspaceEntry: entry, workspaceGroup: group))
                }
            }
        } catch { missing.append(.notes) }
        do {
            let index = try AcademyCatalog.index()
            let locale = AcademyCatalog.preferredLocale(language.identifier, supported: index.locales)
            let pack = try AcademyCatalog.language(locale, index: index)
            let practice = (try? AcademyPracticeBank.domains(locale: locale)) ?? []
            for lesson in pack.lessons + practice.flatMap(\.questions) {
                result.append(Hit(id: "academy-\(lesson.id)", module: .academy, title: lesson.title,
                                  body: lesson.explanation + "\n" + lesson.practice, source: lesson.reference?.absoluteString ?? lesson.source, lessonID: lesson.id))
            }
        } catch { missing.append(.academy) }
        for mission in missions {
            result.append(Hit(id: "mission-" + mission.id.uuidString, module: .missions, title: mission.title,
                              body: [mission.context, mission.outcome, mission.evidence].compactMap { $0 }.joined(separator: "\n"),
                              source: "Workspace · Mission", date: mission.webCreatedAt, missionID: mission.id))
        }
        do {
            for evidence in try NativeEvidenceStore.appStore().load() {
                result.append(Hit(id: "evidence-" + evidence.id, module: .evidence,
                                  title: NativeSkillEvidenceCopy.skillTitle(evidence.skill, language),
                                  body: evidence.proof, source: evidence.ref.isEmpty ? tr("Preuve personnelle", "Personal evidence") : evidence.ref,
                                  date: evidence.createdAt, evidenceID: evidence.id))
            }
        } catch { missing.append(.evidence) }
        guard !Task.isCancelled else { return }
        items = result
        unavailable = missing
    }
}
