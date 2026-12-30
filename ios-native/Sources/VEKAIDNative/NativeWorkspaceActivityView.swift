import SwiftUI
import UniformTypeIdentifiers

/// Calendar windows use local midnight boundaries so DST changes cannot stretch or shorten a day.
enum NativeWorkspaceActivityWindow {
    static func lastSevenDays(now: Date, calendar: Calendar = .current) -> Range<Date> {
        let today = calendar.startOfDay(for: now)
        let lower = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let upper = calendar.date(byAdding: .day, value: 1, to: today)
            ?? today.addingTimeInterval(86_400)
        return lower..<upper
    }

    static func nextReview(after date: Date, count: Int, calendar: Calendar = .current) -> Date {
        let days = [3, 7, 21][min(max(count - 1, 0), 2)]
        return calendar.date(byAdding: .day, value: days, to: date)
            ?? date.addingTimeInterval(Double(days) * 86_400)
    }
}

/// Review dates live beside Workspace v21, not in its backwards-compatible backup.
private struct NativeNoteReview: Codable {
    let count: Int
    let at: Date
    var next: Date { NativeWorkspaceActivityWindow.nextReview(after: at, count: count) }
}

private struct NativeNoteReviews {
    private static func url(in folder: URL) -> URL {
        folder.appendingPathComponent("note-reviews-v1.json")
    }
    static func load(in folder: URL) throws -> [String: NativeNoteReview] {
        do {
            let raw = try NativeWorkspace.boundedRead(url(in: folder))
            let values = try JSONDecoder().decode([String: NativeNoteReview].self, from: raw)
            guard values.count <= NativeWorkspace.groupLimit,
                  values.allSatisfy({ (1...256).contains($0.key.utf16.count)
                    && (1...3).contains($0.value.count) && $0.value.at.timeIntervalSinceReferenceDate.isFinite })
            else { throw NativeWorkspace.Rejection.schema }
            return values
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return [:]
        }
    }

    static func mark(_ id: String, validIDs: Set<String>, repeatSoon: Bool,
                     in folder: URL) throws -> [String: NativeNoteReview] {
        guard validIDs.contains(id) else { throw NativeWorkspace.Rejection.changed }
        var values = try load(in: folder).filter { validIDs.contains($0.key) }
        let count = repeatSoon ? 1 : min((values[id]?.count ?? 0) + 1, 3)
        values[id] = NativeNoteReview(count: count, at: Date())
        let data = try JSONEncoder().encode(values)
        let path = url(in: folder)
        try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try data.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: path, options: [.atomic])
        #endif
        return values
    }
}

struct NativeWorkspaceActivityView: View {
    let language: NativeShellLocale
    @State private var notes: [NativeWorkspace.Entry] = []
    @State private var reviews: [String: NativeNoteReview] = [:]
    @State private var error = false
    @State private var loading = true
    @State private var group: NativeWorkspace.Group = .notes
    @State private var document: NativeWorkspaceMarkdownDocument?
    @State private var exporting = false
    @State private var loadedToken: NativeAccountLoadToken?
    @AppStorage(NativeAccounts.activeSpaceKey) private var activeSpace = ""

    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private func date(_ value: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let result = f.date(from: value) { return result }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: value)
    }
    private var recent: [NativeWorkspace.Entry] {
        let window = NativeWorkspaceActivityWindow.lastSevenDays(now: Date())
        return notes.filter { entry in
            guard let value = date(entry.date) else { return false }
            return window.contains(value)
        }
    }
    private var due: [NativeWorkspace.Entry] {
        let now = Date()
        return notes.filter { (reviews[$0.id]?.next ?? .distantPast) <= now }
            .sorted {
                let left = reviews[$0.id]?.next ?? date($0.date) ?? .distantPast
                let right = reviews[$1.id]?.next ?? date($1.date) ?? .distantPast
                if left != right { return left < right }
                return $0.id < $1.id
            }
    }
    private var reviewedThisWeek: Int {
        let window = NativeWorkspaceActivityWindow.lastSevenDays(now: Date())
        return notes.filter { note in
            guard let reviewed = reviews[note.id]?.at else { return false }
            return window.contains(reviewed)
        }.count
    }
    @State private var weeklyExpanded: Set<String> = []

    private func reviewBinding(_ id: String) -> Binding<Bool> {
        Binding(get: { weeklyExpanded.contains(id) }, set: { expanded in
            if expanded { weeklyExpanded.insert(id) } else { weeklyExpanded.remove(id) }
        })
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            if loading { ProgressView() }
            if error { Text(tr("Données indisponibles", "Data unavailable")).foregroundStyle(.secondary) }
            if !loading && !error && loadedToken?.matchesCurrent() == true {
                Section {
                    Text(tr("\(recent.count) notes ajoutées en sept jours", "\(recent.count) notes added in seven days"))
                    ForEach(recent.prefix(10)) { note in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: note.title).font(.headline)
                            Text(verbatim: note.body).lineLimit(2).font(.subheadline)
                        }
                    }
                } header: { Text(tr("Cette semaine", "This week")) }
                Section {
                    Text(tr("\(reviewedThisWeek) notes relues en sept jours · \(due.count) à revoir", "\(reviewedThisWeek) notes reviewed in seven days · \(due.count) due"))
                        .font(.subheadline).foregroundStyle(.secondary)
                    if due.isEmpty {
                        Text(tr("Tu es à jour. Capture une nouvelle notion ou relis une note récente si nécessaire.", "You are up to date. Capture a new concept or revisit a recent note if useful."))
                    } else {
                        Text(tr("Commence par les trois notes les plus anciennes ou en retard. Essaie de résumer chacune avant de dévoiler son contenu.", "Start with the three oldest or overdue notes. Try summarizing each before revealing its content."))
                            .font(.footnote).foregroundStyle(.secondary)
                        ForEach(Array(due.prefix(3))) { note in
                            DisclosureGroup(isExpanded: reviewBinding(note.id)) {
                                Text(verbatim: note.body).textSelection(.enabled)
                                Button(tr("Relu", "Reviewed")) { mark(note, repeatSoon: false); weeklyExpanded.remove(note.id) }
                                Button(tr("À revoir", "Review again")) { mark(note, repeatSoon: true); weeklyExpanded.remove(note.id) }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(verbatim: note.title)
                                    Text(reviews[note.id] == nil ? tr("Jamais relue", "Never reviewed") : tr("Révision arrivée à échéance", "Review due"))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: { Text(tr("Priorités de la semaine", "Weekly priorities")) }
                Section {
                    if due.isEmpty { Text(tr("Aucune note à revoir", "No notes due")).foregroundStyle(.secondary) }
                    ForEach(due) { note in
                        DisclosureGroup {
                            Text(verbatim: note.body).textSelection(.enabled)
                            Button(tr("Relu", "Reviewed")) { mark(note, repeatSoon: false) }
                            Button(tr("À revoir", "Review again")) { mark(note, repeatSoon: true) }
                        } label: { Text(verbatim: note.title) }
                    }
                } header: { Text(tr("Révision des notes", "Note review")) }
                Section {
                    Picker(tr("Groupe", "Group"), selection: $group) {
                        Text("Second Brain").tag(NativeWorkspace.Group.notes)
                        Text("Studio").tag(NativeWorkspace.Group.studio)
                        Text("Audit").tag(NativeWorkspace.Group.audit)
                    }
                    Text(tr("L’export contient les notes de ce groupe. Vérifie leur confidentialité avant de le partager.", "The export contains this group's notes. Check confidentiality before sharing.")).font(.footnote).foregroundStyle(.secondary)
                    Button(tr("Exporter le Markdown", "Export Markdown")) { export() }
                }
            }
        }
        .navigationTitle(tr("Activité", "Activity"))
        .onAppear { reload() }
        .onChange(of: activeSpace) { _ in
            notes = []; reviews = [:]; weeklyExpanded = []; loadedToken = nil
            document = nil; exporting = false
            reload()
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .plainText, defaultFilename: "VEKAID-\(group.rawValue).md") { result in
            defer { document = nil }
            if case .failure(let failure) = result, (failure as? CocoaError)?.code != .userCancelled { error = true }
        }
    }

    private func store(in folder: URL) -> NativeWorkspaceStore {
        NativeWorkspaceStore(path: folder.appendingPathComponent("workspace-v21.json"))
    }

    private func reload() {
        let token = NativeAccountLoadToken()
        if loadedToken != token { notes = []; reviews = [:]; weeklyExpanded = [] }
        do {
            let folder = try NativeAccounts.personalFolder("VEKAID-Local")
            let notes = try store(in: folder).load()[.notes]
            let reviews = try NativeNoteReviews.load(in: folder)
            guard token.matchesCurrent() else {
                self.notes = []
                self.reviews = [:]
                loadedToken = nil
                error = false
                loading = false
                return
            }
            self.notes = notes
            self.reviews = reviews
            loadedToken = token
            error = false
        } catch { self.error = true }
        loading = false
    }
    private func mark(_ note: NativeWorkspace.Entry, repeatSoon: Bool) {
        guard let token = loadedToken, token.matchesCurrent() else {
            notes = []
            reviews = [:]
            loadedToken = nil
            error = false
            return
        }
        do {
            let folder = try NativeAccounts.personalFolder("VEKAID-Local")
            let current = try store(in: folder).load()[.notes]
            guard current.contains(note) else { throw NativeWorkspace.Rejection.changed }
            let updated = try NativeNoteReviews.mark(note.id, validIDs: Set(current.map(\.id)),
                                                     repeatSoon: repeatSoon, in: folder)
            guard token.matchesCurrent() else {
                notes = []
                reviews = [:]
                loadedToken = nil
                error = false
                return
            }
            reviews = updated
            notes = current
        } catch { self.error = true }
    }
    private func export() {
        guard let token = loadedToken, token.matchesCurrent() else { return }
        do {
            let folder = try NativeAccounts.personalFolder("VEKAID-Local")
            let snapshot = try store(in: folder).load()
            let text = snapshot[group].map { entry in
                "## " + entry.title.replacingOccurrences(of: "\n", with: " ") + "\n\n" + entry.date + "\n\n" + entry.body + "\n"
            }.joined(separator: "\n---\n\n")
            guard token.matchesCurrent() else { return }
            document = NativeWorkspaceMarkdownDocument(data: Data(text.utf8))
            exporting = true
        } catch { self.error = true }
    }
}

private struct NativeWorkspaceMarkdownDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.plainText]
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let value = configuration.file.regularFileContents, value.count <= NativeWorkspace.maxBytes
        else { throw NativeWorkspace.Rejection.size }
        data = value
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
