import SwiftUI
import UniformTypeIdentifiers

struct NativeSkillEvidenceView: View {
    let language: NativeShellLocale
    var targetRecordID: String? = nil
    var portfolioOnly = false
    @State private var records: [NativeSkillEvidence] = []
    @State private var store: NativeEvidenceStore?
    @State private var notice: String?
    @State private var choosing = false
    @State private var exporting = false
    @State private var exportDocument: SkillEvidenceBackupDocument?
    @State private var reading = false
    @State private var preview: NativeEvidenceRegister.Import?

    private func backupCopy(_ key: NativeEvidenceBackupCopy.Key) -> String {
        NativeEvidenceBackupCopy.text(key, language.identifier)
    }

    private func copy(_ key: NativeSkillEvidenceCopy.Key) -> String {
        NativeSkillEvidenceCopy.text(key, language)
    }

    var body: some View {
        Group {
            if portfolioOnly {
                if store != nil { NativePortfolioView(language: language, records: records) }
                else if let notice { Text(notice) }
                else { ProgressView() }
            } else if let targetRecordID {
                if store != nil {
                    if let record = records.first(where: { $0.id == targetRecordID }) {
                        SkillEvidenceDetail(skill: record.skill, language: language, existing: [record], recordOnly: true) { _ in
                            throw NativeEvidenceRegister.Failure.changed
                        }
                    } else {
                        Text(NativeWorkspaceCopy.text(.noResults, language.identifier)).foregroundStyle(.secondary)
                    }
                } else if let notice {
                    Text(notice)
                } else {
                    ProgressView()
                }
            } else {
                evidenceList
            }
        }
        .task { await loadRecords() }
    }

    private var evidenceList: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(copy(.introduction))
                Text(NativeCodeRuleBook.text("Une révision Academy mesure ton apprentissage ; une preuve décrit un résultat que tu as réellement obtenu. Exemple : exercice Git terminé, commandes utilisées et résultat vérifié. Une preuve n’est pas une certification.", "An Academy review measures learning; evidence describes an outcome you actually achieved. Example: a completed Git exercise, commands used and the verified result. Evidence is not a certification.", locale: language.identifier))
                    .font(.subheadline).foregroundStyle(.secondary)
                    .accessibilityIdentifier("native-evidence-example")
                Button(backupCopy(.importBackup)) { choosing = true }
                    .accessibilityIdentifier("native-skills-evidence-import")
                    .disabled(store == nil || reading || exporting)
                Button(backupCopy(.exportBackup), action: prepareExport)
                    .accessibilityIdentifier("native-skills-evidence-export")
                    .disabled(store == nil || reading || exporting)
                Text(backupCopy(.warning))
                    .font(.footnote).foregroundStyle(.secondary)
                if reading { ProgressView() }
                if let notice { Text(notice).foregroundStyle(.secondary) }
            }
            if store != nil {
                Section {
                    NavigationLink {
                        NativePortfolioView(language: language, records: records)
                    } label: {
                        Label(NativeCVCopy.text(.open, language.identifier), systemImage: "person.text.rectangle")
                    }
                    .accessibilityIdentifier("native-open-portfolio")
                }
                ForEach(NativeSkill.allCases) { skill in
                    let selected = records.filter { $0.skill == skill }
                    NavigationLink {
                        SkillEvidenceDetail(skill: skill, language: language, existing: selected) { entry in
                            try write(entry)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(NativeSkillEvidenceCopy.skillTitle(skill, language)).font(.headline)
                            if selected.isEmpty {
                                Text(copy(.toDocument))
                                    .font(.subheadline).foregroundStyle(.secondary)
                            } else {
                                LabeledContent(copy(.evidence), value: selected.count.formatted(.number.locale(language.locale)))
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(Self.title(language))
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
                        return try NativeEvidenceRegister.importBackup(AcademyWebImport.readSelectedFile(url),
                                                                   current: baseline)
                    }.value
                } catch { notice = backupCopy(.rejected) }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .json, defaultFilename: "vekaid-preuves") { result in
            defer { exportDocument = nil }
            switch result {
            case .success:
                notice = backupCopy(.exported)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { exportFailure() }
            }
        }
        .confirmationDialog(NativeReleaseCopy.text(.importPreview, language: language),
                            isPresented: Binding(get: { preview != nil }, set: { if !$0 { preview = nil } }),
                            titleVisibility: .visible, presenting: preview) { plan in
            if !plan.additions.isEmpty {
                Button(NativeWorkspaceCopy.text(.importAction, language.identifier)) { importRecords(plan) }
            }
            Button(NativeReleaseCopy.text(.close, language: language), role: .cancel) { preview = nil }
        } message: { plan in
            Text(NativeReleaseCopy.preview(added: plan.additions.count, kept: plan.kept, language: language))
        }
    }

    @MainActor private func loadRecords() async {
        guard store == nil else { return }
        do {
            let storage = try NativeEvidenceStore.appStore()
            records = try storage.load()
            store = storage
        } catch { notice = copy(.storageUnavailable) }
    }

    static func title(_ language: NativeShellLocale) -> String {
        NativeSkillEvidenceCopy.text(.title, language)
    }

    private func prepareExport() {
        guard let store else { return }
        do {
            exportDocument = SkillEvidenceBackupDocument(bytes: try NativeEvidenceRegister.exportBackup(store.load()))
            notice = nil
            exporting = true
        } catch { exportFailure() }
    }

    private func exportFailure() {
        notice = backupCopy(.exportFailed)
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
            notice = NativeWorkspaceCopy.counts(.imported, language.identifier, [plan.additions.count])
        } catch { notice = backupCopy(.retryImport) }
        preview = nil
    }
}

private struct SkillEvidenceBackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let bytes: Data

    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents,
              !bytes.isEmpty, bytes.count <= AcademyWebImport.maxBytes
        else { throw NativeEvidenceRegister.Failure.limit }
        self.bytes = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

private struct SkillEvidenceDetail: View {
    let skill: NativeSkill
    let language: NativeShellLocale
    let existing: [NativeSkillEvidence]
    var recordOnly: Bool = false
    let save: (NativeSkillEvidence) throws -> Void
    @State private var kind = NativeEvidenceKind.lab
    @State private var proof = ""
    @State private var reference = ""
    @State private var notice: String?

    private func copy(_ key: NativeSkillEvidenceCopy.Key) -> String {
        NativeSkillEvidenceCopy.text(key, language)
    }

    var body: some View {
        VEKAIDSignatureForm {
            if !recordOnly {
                VEKAIDSection(copy(.documentOutcome)) {
                    Picker(copy(.type), selection: $kind) {
                        ForEach(NativeEvidenceKind.allCases) { item in
                            Text(NativeSkillEvidenceCopy.kindTitle(item, language)).tag(item)
                        }
                    }
                    Text(NativeCodeRuleBook.text("Décris ce que tu as fait, le résultat et comment tu l’as vérifié. Ajoute si possible une référence non confidentielle. Exemple : « J’ai créé un environnement de test, lancé les vérifications et obtenu 3 tests réussis. » Ne consigne pas de secret ni de résultat inventé.", "Describe what you did, the result and how you checked it. Optionally add a non-sensitive reference. Example: ‘I set up a test environment, ran checks and got 3 passing tests.’ Do not record secrets or invented results.", locale: language.identifier))
                        .font(.subheadline).foregroundStyle(.secondary)
                    NativeLabeledField(label: copy(.proofPrompt), text: $proof, axis: .vertical, lines: 2...5)
                    NativeLabeledField(label: copy(.referencePrompt), text: $reference)
                    Button(copy(.save), action: commit)
                        .disabled(proof.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                                  proof.utf16.count > NativeEvidenceRegister.maxProof ||
                                  reference.utf16.count > NativeEvidenceRegister.maxReference)
                    if proof.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(NativeCodeRuleBook.text("Décris d’abord un résultat pour activer l’enregistrement.", "Describe an outcome first to enable saving.", locale: language.identifier)).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let notice { Text(notice).foregroundStyle(.secondary) }
                }
            }
            VEKAIDSection(copy(.history)) {
                if existing.isEmpty {
                    Text(copy(.noEvidence))
                        .foregroundStyle(.secondary)
                }
                ForEach(existing.sorted { $0.createdAt > $1.createdAt }) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(NativeSkillEvidenceCopy.kindTitle(item.source, language)).font(.headline)
                        Text(verbatim: item.proof).textSelection(.enabled)
                        if !item.ref.isEmpty {
                            // References are displayed as literal text, never fetched or opened automatically.
                            Text(verbatim: item.ref).font(.footnote).textSelection(.enabled)
                        }
                        #if os(iOS) && canImport(CryptoKit) && canImport(PDFKit) && canImport(Vision)
                        NavigationLink {
                            NativeEvidenceAttachmentView(evidence: item, language: language)
                        } label: {
                            Label(NativeAttachmentCopy.text(.title, language.identifier), systemImage: "paperclip")
                        }
                        .accessibilityIdentifier("native-evidence-attachments-" + item.id)
                        #endif
                    }
                }
            }
        }
        .navigationTitle(NativeSkillEvidenceCopy.skillTitle(skill, language))
    }

    private func commit() {
        do {
            try save(NativeEvidenceRegister.make(skill: skill, kind: kind, proof: proof, reference: reference))
            proof = ""
            reference = ""
            notice = copy(.saved)
        } catch {
            notice = copy(.saveFailure)
        }
    }
}


/// Mission references are portable in the existing evidence ref field, not a new verification claim.
struct NativeMissionProofDraft: View {
    let mission: Mission
    let language: NativeShellLocale
    @Environment(\.dismiss) private var dismiss
    @State private var skill: NativeSkill?
    @State private var kind: NativeEvidenceKind = .project
    @State private var proof = ""
    @State private var failed = false
    @State private var linked: [NativeSkillEvidence] = []

    private func copy(_ key: NativeSkillEvidenceCopy.Key) -> String {
        NativeSkillEvidenceCopy.text(key, language)
    }

    var body: some View {
        VEKAIDSignatureForm {
            Section {
                Text(verbatim: mission.title).font(.headline)
                if let outcome = mission.outcome, !outcome.isEmpty {
                    Text(verbatim: outcome).font(.subheadline).textSelection(.enabled)
                }
                if let evidence = mission.evidence, !evidence.isEmpty {
                    Text(verbatim: evidence).font(.subheadline).textSelection(.enabled)
                }
                Text(NativeExpansionCopy.text(.missionProofWarning, language.identifier))
                    .font(.footnote).foregroundStyle(.secondary)
                Picker(NativeExpansionCopy.text(.chooseSkill, language.identifier), selection: $skill) {
                    Text("—").tag(NativeSkill?.none)
                    ForEach(NativeSkill.allCases) { item in
                        Text(NativeSkillEvidenceCopy.skillTitle(item, language)).tag(Optional(item))
                    }
                }
                Picker(copy(.type), selection: $kind) {
                    ForEach(NativeEvidenceKind.allCases) { item in
                        Text(NativeSkillEvidenceCopy.kindTitle(item, language)).tag(item)
                    }
                }
                NativeLabeledField(label: copy(.proofPrompt), text: $proof, axis: .vertical, lines: 2...5)
                Button(copy(.save)) {
                    guard let skill else { return }
                    do {
                        let store = try NativeEvidenceStore.appStore()
                        let entry = try NativeEvidenceRegister.make(skill: skill, kind: kind, proof: proof,
                                                                      reference: "vekaid-mission:" + mission.id.uuidString)
                        try store.save(store.load() + [entry])
                        dismiss()
                    } catch { failed = true }
                }
                .disabled(skill == nil || proof.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                          proof.utf16.count > NativeEvidenceRegister.maxProof)
                if failed { Text(copy(.saveFailure)).foregroundStyle(.secondary) }
            }
            if !linked.isEmpty {
                Section {
                    ForEach(linked) { item in
                        NavigationLink {
                            NativeSkillEvidenceView(language: language, targetRecordID: item.id)
                        } label: {
                            VStack(alignment: .leading) {
                                Text(NativeSkillEvidenceCopy.skillTitle(item.skill, language)).font(.headline)
                                Text(verbatim: item.proof).lineLimit(3)
                            }
                        }
                    }
                } header: { Text(copy(.history)) }
            }
        }
        .navigationTitle(NativeExpansionCopy.text(.documentMission, language.identifier))
        .task {
            do {
                linked = try NativeEvidenceStore.appStore().load().filter { $0.ref == "vekaid-mission:" + mission.id.uuidString }
            } catch { failed = true }
        }
    }
}


/// A lesson's practice can be documented separately from its quiz result.
struct NativeLessonEvidenceView: View {
    let lessonID: Int
    let title: String
    let practice: String
    let language: NativeShellLocale
    @State private var skill: NativeSkill?
    @State private var kind: NativeEvidenceKind = .lab
    @State private var proof = ""
    @State private var records: [NativeSkillEvidence] = []
    @State private var available = false
    @State private var notice: NativeSkillEvidenceCopy.Key?

    private var reference: String { "vekaid-lesson:" + String(lessonID) }
    private func copy(_ key: NativeSkillEvidenceCopy.Key) -> String { NativeSkillEvidenceCopy.text(key, language) }

    var body: some View {
        VEKAIDSignatureForm {
            Section {
                Text(verbatim: title).font(.headline)
                Text(verbatim: practice).textSelection(.enabled)
                Text(NativeExpansionCopy.text(.missionProofWarning, language.identifier))
                    .font(.footnote).foregroundStyle(.secondary)
                Picker(NativeExpansionCopy.text(.chooseSkill, language.identifier), selection: $skill) {
                    Text("—").tag(NativeSkill?.none)
                    ForEach(NativeSkill.allCases) { item in
                        Text(NativeSkillEvidenceCopy.skillTitle(item, language)).tag(Optional(item))
                    }
                }
                Picker(copy(.type), selection: $kind) {
                    ForEach(NativeEvidenceKind.allCases) { item in
                        Text(NativeSkillEvidenceCopy.kindTitle(item, language)).tag(item)
                    }
                }
                NativeLabeledField(label: copy(.proofPrompt), text: $proof, axis: .vertical, lines: 2...5)
                Button(copy(.save), action: save)
                    .disabled(!available || skill == nil || proof.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              proof.utf16.count > NativeEvidenceRegister.maxProof)
                if let notice { Text(copy(notice)).font(.footnote).foregroundStyle(.secondary) }
            }
            Section {
                if available && records.isEmpty { Text(copy(.noEvidence)).foregroundStyle(.secondary) }
                ForEach(records.sorted { $0.createdAt > $1.createdAt }) { item in
                    NavigationLink {
                        NativeSkillEvidenceView(language: language, targetRecordID: item.id)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(NativeSkillEvidenceCopy.skillTitle(item.skill, language)).font(.headline)
                            Text(verbatim: item.proof).lineLimit(4)
                        }
                    }
                }
            } header: { Text(copy(.history)) }
        }
        .navigationTitle(NativeExpansionCopy.text(.lessonProof, language.identifier))
        .task { reload() }
    }

    private func reload() {
        do {
            records = try NativeEvidenceStore.appStore().load().filter { $0.ref == reference }
            available = true
        } catch { available = false; notice = .storageUnavailable }
    }
    private func save() {
        guard available, let skill else { return }
        do {
            let store = try NativeEvidenceStore.appStore()
            let entry = try NativeEvidenceRegister.make(skill: skill, kind: kind, proof: proof, reference: reference)
            let next = try store.load() + [entry]
            try store.save(next)
            records = next.filter { $0.ref == reference }
            proof = ""
            notice = .saved
        } catch { notice = .saveFailure }
    }
}
