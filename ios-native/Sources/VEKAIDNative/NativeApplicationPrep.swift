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
        let path = try location()
        guard FileManager.default.fileExists(atPath: path.path) else { return nil }
        let bytes = try NativeWorkspace.boundedRead(path)
        guard bytes.count <= 1_000_000 else { throw NativeEvidenceRegister.Failure.limit }
        let draft = try JSONDecoder().decode(Self.self, from: bytes)
        try draft.validate()
        return draft
    }

    func save() throws {
        try validate()
        let bytes = try JSONEncoder().encode(self)
        guard bytes.count <= 1_000_000 else { throw NativeEvidenceRegister.Failure.limit }
        let url = try Self.location()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try bytes.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try bytes.write(to: url, options: .atomic)
        #endif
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
    private var fr: Bool { language.identifier == "fr" }
    private var report: String? {
        ApplicationArgument.report(role: role, employer: employer, orderedIDs: entries.map(\.id), arguments: arguments)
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
                    Button(fr ? "Enregistrer le brouillon" : "Save draft") { confirmSave = true }
                    if !notice.isEmpty { Text(notice).font(.footnote) }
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
            if let draft {
                role = draft.role
                employer = draft.employer
                arguments = draft.arguments
            }
        }
        .confirmationDialog(fr ? "Remplacer le brouillon de candidature de ce compte ?" : "Replace this account’s application draft?", isPresented: $confirmSave, titleVisibility: .visible) {
            Button(fr ? "Enregistrer" : "Save") {
                let rows = entries.reduce(into: [String: ApplicationArgument]()) { result, item in
                    result[item.id] = arguments[item.id] ?? ApplicationArgument()
                }
                do {
                    try ApplicationDraft(role: role, employer: employer, arguments: rows).save()
                    notice = fr ? "Brouillon enregistré sur cet appareil." : "Draft saved on this device."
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
