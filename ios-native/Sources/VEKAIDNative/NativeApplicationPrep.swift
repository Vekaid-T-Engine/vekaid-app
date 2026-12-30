import SwiftUI

struct ApplicationArgument: Codable, Equatable {
    var requirement = ""
    var response = ""

    var complete: Bool {
        [requirement, response].allSatisfy {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    static func report(role: String, employer: String, orderedIDs: [String],
                       arguments: [String: Self]) -> String? {
        let target = role.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty, !orderedIDs.isEmpty else { return nil }
        let company = employer.trimmingCharacters(in: .whitespacesAndNewlines)
        var sections = [company.isEmpty ? target : target + " — " + company]
        for id in orderedIDs {
            guard let argument = arguments[id], argument.complete else { return nil }
            sections.append(argument.requirement.trimmingCharacters(in: .whitespacesAndNewlines)
                            + "\n" + argument.response.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return sections.joined(separator: "\n\n")
    }
}

struct ApplicationDraft: Codable, Equatable {
    let role: String
    let employer: String
    let arguments: [String: ApplicationArgument]

    static func location() throws -> URL {
        try NativeAccounts.personalFolder("VEKAID-Local").appendingPathComponent("application-draft-v1.json")
    }

    func validate() throws {
        guard role.count <= 200, employer.count <= 200, (1...100).contains(arguments.count),
              arguments.allSatisfy({ !$0.key.isEmpty && $0.key.utf8.count <= 100 &&
                  $0.value.response.count <= 2000 && $0.value.requirement.count <= 2000 })
        else { throw NativeEvidenceRegister.Failure.limit }
    }

    static func load() throws -> Self? {
        try read(from: try location())
    }

    static func read(from path: URL) throws -> Self? {
        guard FileManager.default.fileExists(atPath: path.path) else { return nil }
        let bytes = try NativeWorkspace.boundedRead(path)
        guard bytes.count <= 1_000_000 else { throw NativeEvidenceRegister.Failure.limit }
        let draft = try JSONDecoder().decode(Self.self, from: bytes)
        try draft.validate()
        return draft
    }

    func save() throws {
        try write(to: try Self.location())
    }

    func write(to url: URL) throws {
        try validate()
        let bytes = try JSONEncoder().encode(self)
        guard bytes.count <= 1_000_000 else { throw NativeEvidenceRegister.Failure.limit }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try bytes.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try bytes.write(to: url, options: .atomic)
        #endif
    }

    /// Writes only when the on-disk draft is still the revision the screen started from.
    /// A newer draft saved elsewhere is never overwritten silently.
    @discardableResult
    func save(replacing expected: Self?, at url: URL) throws -> Bool {
        let current = try Self.read(from: url)
        guard current == expected else { return false }
        try write(to: url)
        return true
    }

    /// Draft texts whose proof record disappeared stay recoverable in the UI but outside shares.
    func unlinkedArguments(entryIDs: [String]) -> [(id: String, value: ApplicationArgument)] {
        let known = Set(entryIDs)
        return arguments.filter { id, value in
            !known.contains(id) && (!value.requirement.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                !value.response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }.sorted { $0.key < $1.key }.map { (id: $0.key, value: $0.value) }
    }

    /// Compares only the fields edited by the application screen, ignoring recoverable orphan texts.
    func sameVisibleContent(as other: Self, entryIDs: [String]) -> Bool {
        guard role == other.role, employer == other.employer else { return false }
        return entryIDs.allSatisfy { id in
            (arguments[id] ?? ApplicationArgument()) == (other.arguments[id] ?? ApplicationArgument())
        }
    }
}

struct NativeApplicationPrep: View {
    let language: NativeShellLocale
    let entries: [NativeSkillEvidence]
    var draft: ApplicationDraft? = nil
    var allowSave = true
    @State private var loaded = false
    @State private var confirmSave = false
    @State private var notice = ""
    @State private var role = ""
    @State private var employer = ""
    @State private var arguments: [String: ApplicationArgument] = [:]
    @State private var approved = false
    @State private var baseline: ApplicationDraft?
    @State private var draftLocation: URL?
    private var fr: Bool { language.identifier == "fr" }
    private var entryIDs: [String] { entries.map(\.id) }
    private var report: String? {
        ApplicationArgument.report(role: role, employer: employer, orderedIDs: entryIDs, arguments: arguments)
    }
    private var candidate: ApplicationDraft {
        var rows = entries.reduce(into: [String: ApplicationArgument]()) { result, item in
            result[item.id] = arguments[item.id] ?? ApplicationArgument()
        }
        // Preserve texts whose proof disappeared so saving never silently erases recoverable data.
        if let baseline {
            for (id, value) in baseline.arguments where !entryIDs.contains(id) { rows[id] = value }
        }
        return ApplicationDraft(role: role, employer: employer, arguments: rows)
    }
    private var hasUnsavedChanges: Bool {
        guard loaded else { return false }
        return !candidate.sameVisibleContent(as: baseline ?? ApplicationDraft(role: "", employer: "", arguments: [:]), entryIDs: entryIDs)
    }
    private var orphaned: [(id: String, value: ApplicationArgument)] {
        baseline?.unlinkedArguments(entryIDs: entryIDs) ?? []
    }

    private func field(_ id: String, _ path: WritableKeyPath<ApplicationArgument, String>) -> Binding<String> {
        Binding(get: { (arguments[id] ?? ApplicationArgument())[keyPath: path] }, set: { value in
            approved = false
            arguments[id, default: ApplicationArgument()][keyPath: path] = String(value.prefix(2000))
        })
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                TextField(fr ? "Poste visé" : "Target role", text: $role)
                TextField(fr ? "Entreprise (facultatif)" : "Company (optional)", text: $employer)
                Text(fr ? "À chaque preuve, associe une exigence de l’offre et rédige un exemple concret. Seul ton texte sera partagé." : "Match each record to a job requirement and write a specific example. Only your text will be shared.")
                    .font(.footnote)
            }
            if allowSave {
                Section {
                    if hasUnsavedChanges {
                        Label(fr ? "Modifications non enregistrées" : "Unsaved changes", systemImage: "circle.fill")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                            .accessibilityIdentifier("native-application-unsaved")
                    }
                    Button(fr ? "Enregistrer le brouillon" : "Save draft") { confirmSave = true }
                    if !notice.isEmpty { Text(notice).font(.footnote) }
                }
            }
            if !orphaned.isEmpty {
                Section {
                    Text(fr ? "Textes récupérés sans preuve disponible. Ils restent consultables mais ne sont jamais partagés."
                         : "Recovered texts without an available proof. They remain readable and are never shared.")
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(Array(orphaned.enumerated()), id: \.offset) { entry in
                        VStack(alignment: .leading, spacing: 6) {
                            if !entry.element.value.requirement.isEmpty {
                                Text(verbatim: entry.element.value.requirement).font(.subheadline.weight(.semibold))
                                    .textSelection(.enabled)
                            }
                            if !entry.element.value.response.isEmpty {
                                Text(verbatim: entry.element.value.response).font(.subheadline)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                } header: {
                    Text(fr ? "Brouillon à récupérer" : "Draft to recover")
                }
            }
            ForEach(entries) { item in
                Section {
                    Text(NativeSkillEvidenceCopy.skillTitle(item.skill, language)).font(.headline)
                    Text(verbatim: item.proof).font(.subheadline).foregroundStyle(.secondary)
                    TextField(fr ? "Exigence du poste" : "Job requirement", text: field(item.id, \.requirement), axis: .vertical)
                    TextField(fr ? "Mon action et son résultat vérifiable" : "My action and verifiable outcome", text: field(item.id, \.response), axis: .vertical)
                }
            }
            if let report {
                Section {
                    Text(fr ? "Aperçu du texte à partager" : "Sharing preview").font(.headline)
                    Text(verbatim: report).textSelection(.enabled)
                    Toggle(fr ? "J’ai vérifié les faits et retiré les données privées" : "I checked the facts and removed private data", isOn: $approved)
                    if approved {
                        ShareLink(item: report) {
                            Label(fr ? "Partager mes arguments" : "Share my examples", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            draftLocation = try? ApplicationDraft.location()
            if let draft {
                baseline = draft
                role = draft.role
                employer = draft.employer
                arguments = draft.arguments
            } else {
                baseline = nil
            }
        }
        .confirmationDialog(fr ? "Remplacer le brouillon de candidature de ce compte ?" : "Replace this account’s application draft?", isPresented: $confirmSave, titleVisibility: .visible) {
            Button(fr ? "Enregistrer" : "Save") {
                do {
                    guard let url = draftLocation, try ApplicationDraft.location() == url else {
                        notice = fr ? "Le compte a changé. Rien n’a été enregistré." : "The account changed. Nothing was saved."
                        return
                    }
                    if try candidate.save(replacing: baseline, at: url) {
                        baseline = candidate
                        notice = fr ? "Brouillon enregistré sur cet appareil." : "Draft saved on this device."
                    } else {
                        notice = fr ? "Un brouillon plus récent a été enregistré ailleurs. Rien n’a été écrasé."
                            : "A newer draft was saved elsewhere. Nothing was overwritten."
                    }
                } catch { notice = fr ? "Enregistrement impossible. Vérifie la taille du brouillon." : "Could not save. Check the draft size." }
            }
        }
        .onChange(of: arguments) { _ in notice = "" }
        .onChange(of: role) { _ in approved = false; notice = "" }
        .onChange(of: employer) { _ in approved = false; notice = "" }
        .onChange(of: entries) { _ in approved = false; notice = "" }
        .navigationTitle(fr ? "Candidature" : "Application")
    }
}
