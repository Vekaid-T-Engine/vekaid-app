import SwiftUI
import CryptoKit

/// An optional learning thread. Stages are user-reported, never automatic mastery or proof.
struct NativeLearningThread: Codable, Identifiable {
    enum Stage: Int, Codable, CaseIterable {
        case understand, note, learn, apply, prove, done
        func title(_ fr: Bool) -> String {
            switch self {
            case .understand: return fr ? "Comprendre" : "Understand"
            case .note: return fr ? "Noter" : "Capture"
            case .learn: return fr ? "Apprendre" : "Learn"
            case .apply: return fr ? "Appliquer" : "Apply"
            case .prove: return fr ? "Documenter" : "Document"
            case .done: return fr ? "Terminé (déclaré)" : "Complete (self-reported)"
            }
        }
        var next: Stage { Stage(rawValue: rawValue + 1) ?? .done }
    }
    let id: String
    let title: String
    let source: String
    let url: URL
    let summary: String
    let date: String
    var stage: Stage = .understand
    var skipped: [Stage] = []
    var updatedAt = Date()
    var lessonID: Int? = nil
    var missionID: UUID? = nil

    var evidenceReferences: Set<String> {
        var references = Set<String>()
        if let lessonID { references.insert("vekaid-lesson:" + String(lessonID)) }
        if let missionID { references.insert("vekaid-mission:" + missionID.uuidString) }
        return references
    }

    mutating func setLinkedMission(_ id: UUID?, expected: NativeLearningThread, now: Date = Date()) throws {
        guard self.id == expected.id, missionID == expected.missionID, updatedAt == expected.updatedAt else {
            throw NativeWorkspace.Rejection.changed
        }
        missionID = id
        updatedAt = now
    }

    mutating func setLinkedLesson(_ id: Int?, expected: NativeLearningThread, now: Date = Date()) throws {
        guard self.id == expected.id, lessonID == expected.lessonID, updatedAt == expected.updatedAt else {
            throw NativeWorkspace.Rejection.changed
        }
        lessonID = id
        updatedAt = now
    }

    static func make(_ article: NativeBriefingArticle, content: NativeBriefingContent) -> Self {
        let digest = NativeBriefingCapture.digest(article.url)
        return .init(id: digest, title: content.title, source: article.displaySource, url: article.url, summary: content.summary, date: article.date)
    }
}

enum NativeLearningThreadStore {
    private static func url() throws -> URL {
        try NativeAccounts.personalFolder("VEKAID-Local").appendingPathComponent("learning-threads-v1.json")
    }
    private static func validate(_ values: [NativeLearningThread]) throws {
        guard values.count <= 100, Set(values.map(\.id)).count == values.count,
              values.allSatisfy({ thread in thread.id.utf8.count == 64 &&
                thread.id.allSatisfy({ $0.isHexDigit }) &&
                thread.title.utf16.count <= 2048 && thread.summary.utf16.count <= 6000 &&
                thread.source.utf16.count <= 2048 && thread.date.utf16.count <= 64 &&
                NativeBriefingArticle.isPublicReference(thread.url) &&
                thread.updatedAt.timeIntervalSinceReferenceDate.isFinite &&
                Set(thread.skipped).count == thread.skipped.count &&
                thread.skipped.allSatisfy({ $0.rawValue < thread.stage.rawValue }) })
        else { throw NativeWorkspace.Rejection.schema }
    }

    private static func load(from path: URL) throws -> [NativeLearningThread] {
        do {
            let raw = try NativeWorkspace.boundedRead(path)
            let values = try JSONDecoder().decode([NativeLearningThread].self, from: raw)
            try validate(values)
            return values
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile { return [] }
    }

    static func load() throws -> [NativeLearningThread] {
        try load(from: try url())
    }

    private static func save(_ values: [NativeLearningThread], to path: URL) throws {
        try validate(values)
        try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(values)
        guard data.count <= NativeWorkspace.maxBytes else { throw NativeWorkspace.Rejection.size }
        #if os(iOS)
        try data.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: path, options: [.atomic])
        #endif
    }

    @MainActor static func start(_ thread: NativeLearningThread) throws -> NativeLearningThread {
        let path = try url()
        var values = try load(from: path)
        if let existing = values.first(where: { $0.id == thread.id }) { return existing }
        values.append(thread)
        try save(values, to: path)
        return thread
    }

    @MainActor static func linkMission(_ id: UUID?, to thread: NativeLearningThread) throws -> NativeLearningThread {
        let path = try url()
        var values = try load(from: path)
        guard let index = values.firstIndex(where: { $0.id == thread.id }) else { throw NativeWorkspace.Rejection.changed }
        try values[index].setLinkedMission(id, expected: thread)
        try save(values, to: path)
        return values[index]
    }

    @MainActor static func linkLesson(_ id: Int?, to thread: NativeLearningThread) throws -> NativeLearningThread {
        let path = try url()
        var values = try load(from: path)
        guard let index = values.firstIndex(where: { $0.id == thread.id }) else { throw NativeWorkspace.Rejection.changed }
        try values[index].setLinkedLesson(id, expected: thread)
        try save(values, to: path)
        return values[index]
    }

    @MainActor static func advance(_ thread: NativeLearningThread, skip: Bool) throws -> NativeLearningThread {
        let path = try url()
        var values = try load(from: path)
        guard let index = values.firstIndex(where: { $0.id == thread.id }),
              values[index].stage == thread.stage, thread.stage != .done else { throw NativeWorkspace.Rejection.changed }
        if skip { values[index].skipped.append(thread.stage) }
        values[index].stage = thread.stage.next
        values[index].updatedAt = Date()
        try save(values, to: path)
        return values[index]
    }

    @MainActor static func remove(_ id: String) throws {
        let path = try url()
        var values = try load(from: path)
        values.removeAll { $0.id == id }
        try save(values, to: path)
    }
}

struct NativeLearningThreadsView: View {
    let language: NativeShellLocale
    @State private var threads: [NativeLearningThread] = []
    @State private var failed = false
    @State private var token = NativeAccountLoadToken()
    private var fr: Bool { language.identifier == "fr" }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            if !token.matchesCurrent() {
                Text(fr ? "Fils indisponibles dans cet espace." : "Threads unavailable in this space.").foregroundStyle(.secondary)
            } else if failed { Text(fr ? "Lecture impossible" : "Unable to load").foregroundStyle(.secondary) }
            else if threads.isEmpty { Text(fr ? "Ouvre un fil depuis une actualité." : "Open a thread from a news article.").foregroundStyle(.secondary) }
            else {
                ForEach(threads.sorted { $0.updatedAt > $1.updatedAt }) { thread in
                    NavigationLink {
                        NativeLearningThreadView(language: language, thread: thread)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verbatim: thread.title).font(.headline)
                            Text(thread.stage.title(fr)).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(fr ? "Fils d’apprentissage" : "Learning threads")
        .onAppear {
            let current = NativeAccountLoadToken()
            token = current
            do {
                let loaded = try NativeLearningThreadStore.load()
                guard current.matchesCurrent() else { threads = []; failed = false; return }
                threads = loaded
                failed = false
            } catch {
                guard current.matchesCurrent() else { threads = []; failed = false; return }
                failed = true
            }
        }
    }
}

struct NativeLearningThreadView: View {
    let language: NativeShellLocale
    @State private var thread: NativeLearningThread
    init(language: NativeShellLocale, thread: NativeLearningThread) {
        self.language = language
        _thread = State(initialValue: thread)
    }
    @State private var note: NativeWorkspace.Entry?
    @State private var deletedNote: NativeWorkspace.TrashRecord?
    @State private var noteFailed = false
    @State private var saved = false
    @State private var failed = false
    @State private var confirmDelete = false
    @State private var originToken = NativeAccountLoadToken()
    @State private var loadedToken: NativeAccountLoadToken?
    @State private var unavailable = false
    @Environment(\.dismiss) private var dismiss
    private var fr: Bool { language.identifier == "fr" }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            if unavailable || !originToken.matchesCurrent() || loadedToken?.matchesCurrent() == false {
                Text(fr ? "Fil indisponible dans cet espace." : "Thread unavailable in this space.")
                    .foregroundStyle(.secondary)
            } else {
            Section {
                Text(verbatim: thread.title).font(.title2.bold())
                Text(verbatim: thread.source + " · " + thread.date).font(.caption)
                Link(destination: thread.url) { Label(fr ? "Source originale" : "Original source", systemImage: "link") }
                if !saved {
                    Button(fr ? "Commencer ou reprendre" : "Start or resume") { start() }
                } else {
                    Text(thread.stage.title(fr)).font(.headline)
                    ProgressView(value: Double(thread.stage.rawValue), total: 5)
                    if !thread.skipped.isEmpty {
                        Text((fr ? "Étapes ignorées : " : "Skipped stages: ") + thread.skipped.map { $0.title(fr) }.joined(separator: ", ")).font(.footnote)
                    }
                }
                if failed { Text(fr ? "Enregistrement impossible" : "Unable to save").foregroundStyle(.secondary) }
            }
            if saved {
                if thread.lessonID != nil || thread.stage.rawValue >= NativeLearningThread.Stage.learn.rawValue {
                    NativeThreadLessonSection(language: language, thread: $thread)
                }
                if thread.missionID != nil || thread.stage.rawValue >= NativeLearningThread.Stage.apply.rawValue {
                    NativeThreadMissionSection(language: language, thread: $thread)
                }
                if thread.stage == .note || note != nil || deletedNote != nil || noteFailed {
                    Section {
                        if let note {
                            NavigationLink {
                                NativeWorkspaceView(language: language, notesOnly: true, target: note, targetGroup: .notes)
                            } label: { Label(note.title, systemImage: "note.text") }
                        } else if let deletedNote {
                            Button(fr ? "Restaurer ma note supprimée" : "Restore my deleted note") {
                                guard ensureCurrentSpace() else { return }
                                do {
                                    _ = try NativeWorkspaceStore.defaultStore().restoreTrash(deletedNote)
                                    refreshNote()
                                } catch { noteFailed = true }
                            }
                        } else if !noteFailed {
                            Button(NativeExpansionCopy.text(.capture, language.identifier)) { captureNote() }
                                .accessibilityIdentifier("native-thread-capture")
                        }
                        if noteFailed {
                            Button(fr ? "Réessayer de charger la note" : "Retry loading note") { refreshNote() }
                        }
                    } header: { Text("Second Brain") }
                }
                Section {
                    switch thread.stage {
                    case .understand:
                        Text(verbatim: thread.summary).textSelection(.enabled)
                    case .note:
                        Text(verbatim: thread.summary).font(.subheadline)
                    case .learn:
                        NavigationLink { AcademyView() } label: { Label("Academy", systemImage: "graduationcap") }
                    case .apply:
                        NavigationLink { NativeWorkspaceView(language: language) } label: { Label("Workspace", systemImage: "tray.full") }
                    case .prove:
                        NavigationLink { NativeSkillEvidenceView(language: language) } label: { Label(fr ? "Documenter le résultat" : "Document the outcome", systemImage: "doc.text") }
                    case .done:
                        if !thread.evidenceReferences.isEmpty {
                            NavigationLink {
                                NativeSkillEvidenceView(language: language, portfolioOnly: true,
                                                        portfolioReferences: thread.evidenceReferences)
                            } label: {
                                Label(NativePortfolioView.linkedTitle(language.identifier), systemImage: "link")
                            }
                            .accessibilityIdentifier("native-thread-linked-portfolio")
                        }
                        NavigationLink { NativeSkillEvidenceView(language: language, portfolioOnly: true) } label: {
                            Label(NativeCVCopy.text(.open, language.identifier), systemImage: "person.text.rectangle")
                        }
                        Text(fr ? "Ton parcours est enregistré. Il ne valide pas automatiquement une compétence." : "Your progress is recorded. It does not automatically verify a skill.").font(.subheadline)
                    }
                    if thread.stage != .done {
                        Button(fr ? "Étape faite" : "Stage completed") { advance(false) }
                        Button(fr ? "Passer cette étape" : "Skip this stage") { advance(true) }
                    }
                }
                Button(fr ? "Supprimer le fil" : "Delete thread", role: .destructive) { confirmDelete = true }
            }
            }
        }
        .navigationTitle(fr ? "Fil d’apprentissage" : "Learning thread")
        .task { loadThread() }
        .onAppear {
            if unavailable || !originToken.matchesCurrent() { loadThread() }
            else { refreshNote() }
        }
        .confirmationDialog(fr ? "Supprimer ce fil ?" : "Delete this thread?", isPresented: $confirmDelete) {
            Button(fr ? "Supprimer" : "Delete", role: .destructive) {
                guard ensureCurrentSpace() else { return }
                do { try NativeLearningThreadStore.remove(thread.id); dismiss() }
                catch { failed = true }
            }
        }
    }

    private func markUnavailable() {
        unavailable = true
        saved = false
        failed = false
        loadedToken = nil
        note = nil
        deletedNote = nil
        noteFailed = false
    }

    private func ensureCurrentSpace() -> Bool {
        guard originToken.matchesCurrent(), loadedToken?.matchesCurrent() != false else {
            markUnavailable()
            return false
        }
        return true
    }

    private func loadThread() {
        let token = NativeAccountLoadToken()
        guard originToken == token else { markUnavailable(); return }
        do {
            let values = try NativeLearningThreadStore.load()
            guard token.matchesCurrent(), originToken.matchesCurrent() else { markUnavailable(); return }
            if let current = values.first(where: { $0.id == thread.id }) {
                thread = current
                saved = true
                loadedToken = token
            } else {
                saved = false
                loadedToken = nil
            }
            unavailable = false
            failed = false
            refreshNote()
        } catch {
            guard token.matchesCurrent() else { markUnavailable(); return }
            failed = true
        }
    }

    private func refreshNote() {
        guard originToken.matchesCurrent() else { markUnavailable(); return }
        note = nil
        deletedNote = nil
        do {
            guard NativeBriefingCapture.digest(thread.url) == thread.id else { throw NativeWorkspace.Rejection.schema }
            let store = try NativeWorkspaceStore.defaultStore()
            let snapshot = try store.load()
            let id = "article-" + thread.id
            let found = snapshot[.notes].first { $0.id == id }
            let removed = found == nil ? try store.trash(in: snapshot).first { $0.group == .notes && $0.entry.id == id } : nil
            guard originToken.matchesCurrent() else { markUnavailable(); return }
            note = found
            deletedNote = removed
            noteFailed = false
        } catch { noteFailed = true }
    }

    @MainActor private func captureNote() {
        guard ensureCurrentSpace() else { return }
        do {
            guard NativeBriefingCapture.digest(thread.url) == thread.id else { throw NativeWorkspace.Rejection.schema }
            _ = try NativeBriefingCapture.capture(url: thread.url, title: thread.title, source: thread.source,
                                                  date: thread.date, language: "", summary: thread.summary)
            refreshNote()
        } catch NativeBriefingCapture.Conflict.inTrash { refreshNote() }
        catch { noteFailed = true }
    }

    private func start() {
        guard ensureCurrentSpace() else { return }
        do {
            thread = try NativeLearningThreadStore.start(thread)
            saved = true
            loadedToken = originToken
            failed = false
        } catch { failed = true }
    }
    private func advance(_ skip: Bool) {
        guard ensureCurrentSpace() else { return }
        do { thread = try NativeLearningThreadStore.advance(thread, skip: skip); failed = false }
        catch { failed = true }
    }
}

private struct NativeThreadLessonSection: View {
    let language: NativeShellLocale
    @Binding var thread: NativeLearningThread
    @State private var lessons: [AcademyLesson] = []
    @State private var loaded = false
    @State private var failed = false
    @State private var choosing = false
    @State private var query = ""
    @State private var saveFailed = false
    private let space = NativeAccountLoadToken()
    private var fr: Bool { language.identifier == "fr" }

    private var matches: [AcademyLesson] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return lessons }
        return lessons.filter { lesson in
            lesson.title.localizedStandardContains(term) ||
            lesson.topic.localizedStandardContains(term) ||
            lesson.searchTerms.contains { $0.localizedStandardContains(term) }
        }
    }

    var body: some View {
        Section {
            if failed {
                Button(fr ? "Réessayer de charger Academy" : "Retry loading Academy") { load() }
            } else if !loaded {
                ProgressView()
            } else {
                if let id = thread.lessonID {
                    if let lesson = lessons.first(where: { $0.id == id }) {
                        NavigationLink { AcademyView(targetLessonID: id) } label: {
                            Label(lesson.title, systemImage: "graduationcap")
                        }
                        Text(verbatim: lesson.practice).font(.subheadline).textSelection(.enabled)
                        NavigationLink {
                            NativeLessonEvidenceView(lessonID: id, title: lesson.title,
                                                     practice: lesson.practice, language: language)
                        } label: {
                            Label(NativeExpansionCopy.text(.lessonProof, language.identifier), systemImage: "doc.text")
                        }
                    } else {
                        Text(fr ? "Leçon indisponible dans ce catalogue." : "Lesson unavailable in this catalog.")
                    }
                    Button(fr ? "Détacher la leçon" : "Unlink lesson") { link(nil) }
                }
                Button(thread.lessonID == nil ? (fr ? "Associer une leçon" : "Link a lesson") :
                       (fr ? "Changer de leçon" : "Change lesson")) {
                    query = ""
                    saveFailed = false
                    choosing = true
                }
                .accessibilityIdentifier("native-thread-choose-lesson")
                if saveFailed { failureLabel }
            }
        } header: { Text("Academy") }
        .task(id: language.identifier) { load() }
        .sheet(isPresented: $choosing) {
            NavigationStack {
                List {
                    if saveFailed { failureLabel }
                    let results = matches
                    if results.isEmpty { Text(fr ? "Aucune leçon trouvée" : "No lessons found") }
                    ForEach(results) { lesson in
                        Button {
                            link(lesson.id)
                        } label: {
                            VStack(alignment: .leading) {
                                Text(verbatim: lesson.title)
                                Text(verbatim: lesson.topic).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .searchable(text: $query, prompt: Text(fr ? "Sujet ou mot-clé" : "Topic or keyword"))
                .navigationTitle("Academy")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(fr ? "Annuler" : "Cancel") { choosing = false }
                    }
                }
            }
        }
    }

    private var failureLabel: some View {
        Text(fr ? "Modification impossible. Rouvre le fil pour vérifier son état." :
             "Unable to save. Reopen the thread to check its state.").font(.footnote)
    }

    private func load() {
        do {
            let index = try AcademyCatalog.index()
            let locale = AcademyCatalog.preferredLocale(language.identifier, supported: index.locales)
            let pack = try AcademyCatalog.language(locale, index: index)
            let practice = (try? AcademyPracticeBank.domains(locale: locale)) ?? []
            var seen = Set<Int>()
            lessons = (pack.lessons + practice.flatMap(\.questions)).filter { seen.insert($0.id).inserted }
            failed = false
            loaded = true
        } catch { failed = true }
    }

    @MainActor private func link(_ id: Int?) {
        guard space.matchesCurrent() else { saveFailed = true; return }
        do {
            thread = try NativeLearningThreadStore.linkLesson(id, to: thread)
            saveFailed = false
            choosing = false
        } catch { saveFailed = true }
    }
}

struct ThreadMissionAccess {
    let missions: [Mission]
    let update: (Mission, Mission) -> Bool
    let create: (Mission) -> Bool
}

private enum ThreadMissionKey: EnvironmentKey {
    static let defaultValue: ThreadMissionAccess? = nil
}

extension EnvironmentValues {
    var threadMissionAccess: ThreadMissionAccess? {
        get { self[ThreadMissionKey.self] }
        set { self[ThreadMissionKey.self] = newValue }
    }
}

private struct NativeThreadMissionSection: View {
    let language: NativeShellLocale
    @Binding var thread: NativeLearningThread
    @Environment(\.threadMissionAccess) private var access
    @State private var draftID = UUID()
    @State private var savedWithoutLink = false
    @State private var failed = false
    private let space = NativeAccountLoadToken()
    private var fr: Bool { language.identifier == "fr" }

    var body: some View {
        Section {
            if let access {
                if let id = thread.missionID {
                    if let mission = access.missions.first(where: { $0.id == id }) {
                        NavigationLink {
                            NativeMissionEditor(mission: mission, language: language) { updated in
                                access.update(mission, updated)
                            }
                        } label: {
                            Label(mission.title, systemImage: mission.completed ? "checkmark.circle" : "circle")
                        }
                        if let outcome = mission.outcome, !outcome.isEmpty {
                            Text(verbatim: outcome).font(.subheadline).textSelection(.enabled)
                        }
                        NavigationLink {
                            NativeMissionProofDraft(mission: mission, language: language)
                        } label: {
                            Label(NativeExpansionCopy.text(.documentMission, language.identifier), systemImage: "doc.text")
                        }
                    } else {
                        Text(fr ? "Mission introuvable dans cet espace." : "Mission not found in this space.")
                    }
                    Button(fr ? "Détacher la mission" : "Unlink mission") { link(nil) }
                }
                if thread.missionID == nil && !savedWithoutLink {
                    NavigationLink {
                        NativeMissionEditor(mission: Mission(id: draftID, title: ""),
                                            language: language, creating: true) { draft in
                            guard space.matchesCurrent(), access.create(draft) else { return false }
                            draftID = UUID()
                            do {
                                thread = try NativeLearningThreadStore.linkMission(draft.id, to: thread)
                                failed = false
                            } catch { savedWithoutLink = true }
                            return true
                        }
                    } label: {
                        Label(fr ? "Créer et associer une mission" : "Create and link a mission", systemImage: "plus.circle")
                    }
                }
                if savedWithoutLink {
                    Text(fr ? "Mission enregistrée sans lien. Rouvre le fil et choisis la mission existante." :
                         "Mission saved but not linked. Reopen the thread and select the existing mission.")
                }
                if !access.missions.isEmpty {
                    Menu {
                        ForEach(access.missions) { mission in
                            Button { link(mission.id) } label: {
                                Label(mission.title, systemImage: mission.id == thread.missionID ? "checkmark" : "doc")
                            }
                        }
                    } label: {
                        Label(fr ? "Choisir une mission" : "Choose a mission", systemImage: "link")
                    }
                    .accessibilityIdentifier("native-thread-choose-mission")
                }
                if failed {
                    Text(fr ? "Rouvre le fil pour vérifier la mission associée." : "Reopen the thread to check the linked mission.")
                }
            } else {
                Text(fr ? "Missions indisponibles." : "Missions unavailable.")
            }
        } header: { Text("Missions") }
    }

    @MainActor private func link(_ id: UUID?) {
        guard space.matchesCurrent(), let access, id == nil || access.missions.contains(where: { $0.id == id }) else {
            failed = true
            return
        }
        do {
            thread = try NativeLearningThreadStore.linkMission(id, to: thread)
            savedWithoutLink = false
            failed = false
        } catch { failed = true }
    }
}
