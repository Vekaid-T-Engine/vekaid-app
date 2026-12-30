import SwiftUI

struct ApplicationArgument: Equatable {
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

struct NativeApplicationPrep: View {
    let language: NativeShellLocale
    let entries: [NativeSkillEvidence]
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
                Text(fr ? "Brouillon temporaire. À chaque preuve, associe une exigence de l’offre et rédige un exemple concret. Seul ton texte sera partagé." : "Temporary draft. Match each record to a job requirement and write a specific example. Only your text will be shared.")
                    .font(.footnote)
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
        .onChange(of: role) { _ in approved = false }
        .onChange(of: employer) { _ in approved = false }
        .onChange(of: entries) { _ in approved = false }
        .navigationTitle(fr ? "Candidature" : "Application")
    }
}
