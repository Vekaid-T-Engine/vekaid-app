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
        return Array(items.lazy.filter {
            (filter == nil || $0.module == filter) && [$0.title, $0.body, $0.source].contains { $0.localizedStandardContains(term) }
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
                } label: {
                    resultLabel(item)
                }
            }
        }
        .searchable(text: $query, prompt: Text(tr("Rechercher partout", "Search everywhere")))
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
            for lesson in pack.lessons {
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
