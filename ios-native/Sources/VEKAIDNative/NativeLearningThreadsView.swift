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

    static func make(_ article: NativeBriefingArticle, content: NativeBriefingContent) -> Self {
        let digest = SHA256.hash(data: Data(article.url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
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

    static func load() throws -> [NativeLearningThread] {
        do {
            let raw = try NativeWorkspace.boundedRead(url())
            let values = try JSONDecoder().decode([NativeLearningThread].self, from: raw)
            try validate(values)
            return values
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile { return [] }
    }

    private static func save(_ values: [NativeLearningThread]) throws {
        try validate(values)
        let path = try url()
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
        var values = try load()
        if let existing = values.first(where: { $0.id == thread.id }) { return existing }
        values.append(thread)
        try save(values)
        return thread
    }

    @MainActor static func advance(_ thread: NativeLearningThread, skip: Bool) throws -> NativeLearningThread {
        var values = try load()
        guard let index = values.firstIndex(where: { $0.id == thread.id }),
              values[index].stage == thread.stage, thread.stage != .done else { throw NativeWorkspace.Rejection.changed }
        if skip { values[index].skipped.append(thread.stage) }
        values[index].stage = thread.stage.next
        values[index].updatedAt = Date()
        try save(values)
        return values[index]
    }

    @MainActor static func remove(_ id: String) throws {
        var values = try load()
        values.removeAll { $0.id == id }
        try save(values)
    }
}

struct NativeLearningThreadsView: View {
    let language: NativeShellLocale
    @State private var threads: [NativeLearningThread] = []
    @State private var failed = false
    private var fr: Bool { language.identifier == "fr" }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            if failed { Text(fr ? "Lecture impossible" : "Unable to load").foregroundStyle(.secondary) }
            else if threads.isEmpty { Text(fr ? "Ouvre un fil depuis une actualité." : "Open a thread from a news article.").foregroundStyle(.secondary) }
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
        .navigationTitle(fr ? "Fils d’apprentissage" : "Learning threads")
        .onAppear {
            do { threads = try NativeLearningThreadStore.load(); failed = false }
            catch { failed = true }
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
    @State private var saved = false
    @State private var failed = false
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss
    private var fr: Bool { language.identifier == "fr" }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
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
                Section {
                    switch thread.stage {
                    case .understand:
                        Text(verbatim: thread.summary).textSelection(.enabled)
                    case .note:
                        NavigationLink { NativeWorkspaceView(language: language, notesOnly: true) } label: {
                            Label("Second Brain", systemImage: "note.text")
                        }
                        Text(fr ? "Enregistre une note liée à la source ou utilise Capturer dans l’article." : "Save a note linked to the source or use Capture on the article.").font(.footnote)
                    case .learn:
                        NavigationLink { AcademyView() } label: { Label("Academy", systemImage: "graduationcap") }
                    case .apply:
                        NavigationLink { NativeWorkspaceView(language: language) } label: { Label("Workspace", systemImage: "tray.full") }
                    case .prove:
                        NavigationLink { NativeSkillEvidenceView(language: language) } label: { Label(fr ? "Documenter le résultat" : "Document the outcome", systemImage: "doc.text") }
                    case .done:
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
        .navigationTitle(fr ? "Fil d’apprentissage" : "Learning thread")
        .task {
            do { if let current = try NativeLearningThreadStore.load().first(where: { $0.id == thread.id }) { thread = current; saved = true } }
            catch { failed = true }
        }
        .confirmationDialog(fr ? "Supprimer ce fil ?" : "Delete this thread?", isPresented: $confirmDelete) {
            Button(fr ? "Supprimer" : "Delete", role: .destructive) {
                do { try NativeLearningThreadStore.remove(thread.id); dismiss() }
                catch { failed = true }
            }
        }
    }
    private func start() {
        do { thread = try NativeLearningThreadStore.start(thread); saved = true; failed = false }
        catch { failed = true }
    }
    private func advance(_ skip: Bool) {
        do { thread = try NativeLearningThreadStore.advance(thread, skip: skip); failed = false }
        catch { failed = true }
    }
}
