import SwiftUI
import UniformTypeIdentifiers

struct NativeSkillEvidenceView: View {
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }
    @State private var records: [NativeSkillEvidence] = []
    @State private var store: NativeEvidenceStore?
    @State private var notice: String?
    @State private var choosing = false
    @State private var reading = false
    @State private var preview: NativeEvidenceRegister.Import?

    var body: some View {
        List {
            Section {
                Text(fr
                     ? "Les preuves décrivent des résultats observables, pas un niveau ni une certification."
                     : "Evidence describes observable results, not a score or certification.")
                Button(fr ? "Importer les preuves du Web" : "Import Web evidence") { choosing = true }
                    .disabled(store == nil || reading)
                if reading { ProgressView() }
                if let notice { Text(notice).foregroundStyle(.secondary) }
            }
            if store != nil {
                ForEach(NativeSkill.allCases) { skill in
                    let selected = records.filter { $0.skill == skill }
                    NavigationLink {
                        SkillEvidenceDetail(skill: skill, french: fr, existing: selected) { entry in
                            try write(entry)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(skill.title(french: fr)).font(.headline)
                            if selected.isEmpty {
                                Text(fr ? "À documenter" : "Not documented yet")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            } else {
                                LabeledContent(fr ? "Preuves" : "Evidence", value: selected.count.formatted())
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(Self.title(language))
        .task {
            guard store == nil else { return }
            do {
                let storage = try NativeEvidenceStore.appStore()
                records = try storage.load()
                store = storage
            } catch {
                notice = fr ? "Registre local indisponible. Aucune donnée modifiée."
                            : "Local evidence is unavailable. No data was changed."
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            notice = nil
            let baseline = records
            Task { @MainActor in
                defer { reading = false }
                do {
                    preview = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        return try NativeEvidenceRegister.importWeb(AcademyWebImport.readSelectedFile(url),
                                                                   current: baseline)
                    }.value
                } catch { notice = fr ? "Sauvegarde Web incompatible. Import annulé."
                                      : "Incompatible Web backup. Nothing was imported." }
            }
        }
        .confirmationDialog(fr ? "Aperçu de l’import" : "Import preview",
                            isPresented: Binding(get: { preview != nil }, set: { if !$0 { preview = nil } }),
                            titleVisibility: .visible, presenting: preview) { plan in
            if !plan.additions.isEmpty {
                Button(fr ? "Ajouter les preuves" : "Add evidence") { importRecords(plan) }
            }
            Button(fr ? "Fermer" : "Close", role: .cancel) { preview = nil }
        } message: { plan in
            Text(fr ? "\(plan.additions.count) à ajouter, \(plan.kept) preuves déjà présentes et conservées."
                    : "\(plan.additions.count) to add, \(plan.kept) existing records kept.")
        }
    }

    static func title(_ language: NativeShellLocale) -> String {
        language.identifier == "fr" ? "Preuves de compétences" : "Skills evidence"
    }

    private func write(_ entry: NativeSkillEvidence) throws {
        guard let store else { throw NativeEvidenceRegister.Failure.changed }
        let proposal = try store.load() + [entry]
        try store.save(proposal)
        records = proposal
    }

    private func importRecords(_ plan: NativeEvidenceRegister.Import) {
        do {
            guard let store else { return }
            let proposal = try plan.apply(to: store.load())
            try store.save(proposal)
            records = proposal
            notice = fr ? "Import terminé ; les preuves existantes ont été conservées."
                        : "Import complete; existing evidence was kept."
        } catch { notice = fr ? "Import non effectué. Sélectionne à nouveau le fichier."
                              : "Nothing was imported. Select the file again." }
        preview = nil
    }
}

private struct SkillEvidenceDetail: View {
    let skill: NativeSkill
    let french: Bool
    let existing: [NativeSkillEvidence]
    let save: (NativeSkillEvidence) throws -> Void
    @State private var kind = NativeEvidenceKind.lab
    @State private var proof = ""
    @State private var reference = ""
    @State private var notice: String?

    var body: some View {
        Form {
            Section(french ? "Documenter un résultat" : "Document an outcome") {
                Picker("Type", selection: $kind) {
                    ForEach(NativeEvidenceKind.allCases) { item in
                        Text(item.title(french: french)).tag(item)
                    }
                }
                TextField(french ? "Ce que la preuve démontre" : "What the evidence shows", text: $proof, axis: .vertical)
                    .lineLimit(2...5)
                TextField(french ? "Référence (facultative)" : "Reference (optional)", text: $reference)
                Button(french ? "Enregistrer la preuve" : "Save evidence", action: commit)
                    .disabled(proof.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              proof.utf16.count > NativeEvidenceRegister.maxProof ||
                              reference.utf16.count > NativeEvidenceRegister.maxReference)
                if let notice { Text(notice).foregroundStyle(.secondary) }
            }
            Section(french ? "Historique" : "History") {
                if existing.isEmpty {
                    Text(french ? "Aucune preuve enregistrée." : "No evidence recorded.")
                        .foregroundStyle(.secondary)
                }
                ForEach(existing.sorted { $0.createdAt > $1.createdAt }) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.source.title(french: french)).font(.headline)
                        Text(verbatim: item.proof).textSelection(.enabled)
                        if !item.ref.isEmpty {
                            // References are displayed as literal text, never fetched or opened automatically.
                            Text(verbatim: item.ref).font(.footnote).textSelection(.enabled)
                        }
                    }
                }
            }
        }
        .navigationTitle(skill.title(french: french))
    }

    private func commit() {
        do {
            try save(NativeEvidenceRegister.make(skill: skill, kind: kind, proof: proof, reference: reference))
            proof = ""
            reference = ""
            notice = french ? "Preuve enregistrée sur cet appareil." : "Evidence saved on this device."
        } catch {
            notice = french ? "Impossible d’enregistrer la preuve." : "Could not save evidence."
        }
    }
}
