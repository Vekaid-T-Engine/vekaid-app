import SwiftUI
import UniformTypeIdentifiers

struct NativeSkillEvidenceView: View {
    let language: NativeShellLocale
    var targetRecordID: String? = nil
    var portfolioOnly = false
    var portfolioReferences: Set<String>? = nil
    @State private var records: [NativeSkillEvidence] = []
    @State private var store: NativeEvidenceStore?
    @State private var notice: String?
    @State private var secureBackup = false
    @State private var pendingSecureImport: NativeEvidenceRegister.Import?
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
                if store != nil {
                    NativePortfolioView(language: language,
                        records: NativeEvidenceRegister.filtered(records, references: portfolioReferences),
                        linkedOnly: portfolioReferences != nil)
                }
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
                Button(language.identifier == "fr" ? "Sauvegarde chiffrée des preuves" : "Encrypted evidence backup") {
                    pendingSecureImport = nil
                    secureBackup = true
                }
                .disabled(store == nil || reading || exporting)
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
        .sheet(isPresented: $secureBackup, onDismiss: {
            if let plan = pendingSecureImport {
                pendingSecureImport = nil
                preview = plan
            }
        }) {
            NativeSecureBackupView<NativeEvidenceRegister.Import>(
                french: language.identifier == "fr", scope: .evidence, canExport: true,
                encode: { try NativeEvidenceRegister.exportBackup(records) },
                decode: { [records] in try NativeEvidenceRegister.importBackup($0, current: records) }
            ) { plan in
                pendingSecureImport = plan
                secureBackup = false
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

struct SkillEvidenceBackupDocument: FileDocument {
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
                        #if canImport(CryptoKit)
                        NativeEvidenceReviewBadge(evidence: item, language: language)
                        NavigationLink {
                            NativeEvidenceReviewView(evidence: item, language: language)
                        } label: {
                            Label(language.identifier == "fr" ? "Documenter ma vérification" : "Document my review", systemImage: "checkmark.shield")
                        }
                        #endif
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
    private let reference: String
    private let legacyReferences: Set<String>
    private let audit: NativeWorkspace.Entry?
    let title: String
    let practice: String
    let language: NativeShellLocale

    init(lessonID: Int, title: String, practice: String, language: NativeShellLocale) {
        reference = "vekaid-lesson:" + String(lessonID)
        legacyReferences = []
        audit = nil
        self.title = title
        self.practice = practice
        self.language = language
    }

    init(ticketLab language: NativeShellLocale) {
        reference = TicketLabField.evidenceReference
        legacyReferences = []
        audit = nil
        self.language = language
        title = language.identifier == "fr" ? "Anonymiser un ticket" : "Redact a ticket"
        practice = language.identifier == "fr" ? "Décris les catégories retirées et explique ce que tu as conservé pour le diagnostic. Ne recopie aucune donnée personnelle." : "Describe the categories removed and explain which diagnostic details you retained. Do not copy personal data."
        _skill = State(initialValue: .security)
    }

    init(exercise: AcademySafetyExercise, language: NativeShellLocale) {
        reference = exercise.evidenceReference
        legacyReferences = exercise.evidenceReferences.subtracting([exercise.evidenceReference])
        audit = nil
        self.language = language
        title = exercise.title(language.identifier == "fr")
        practice = exercise.task(language.identifier == "fr")
    }

    init(audit: NativeWorkspace.Entry, language: NativeShellLocale) {
        self.audit = audit
        self.language = language
        title = audit.title
        practice = audit.date
        reference = "vekaid-audit:" + audit.id
        legacyReferences = []
    }

    private func validateSource() throws {
        guard let audit else { return }
        let snapshot = try NativeWorkspaceStore.defaultStore().load()
        guard snapshot[.audit].contains(audit) else { throw NativeWorkspace.Rejection.changed }
    }
    @State private var skill: NativeSkill?
    @State private var kind: NativeEvidenceKind = .lab
    @State private var proof = ""
    @State private var records: [NativeSkillEvidence] = []
    @State private var available = false
    @State private var notice: NativeSkillEvidenceCopy.Key?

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
                            #if canImport(CryptoKit)
                            NativeEvidenceReviewBadge(evidence: item, language: language)
                            #endif
                        }
                    }
                }
            } header: { Text(copy(.history)) }
        }
        .navigationTitle(audit == nil ? NativeExpansionCopy.text(.lessonProof, language.identifier) :
            (language.identifier == "fr" ? "Preuves liées à la fiche" : "Linked evidence"))
        .task { reload() }
    }

    private func reload() {
        do {
            try validateSource()
            records = try NativeEvidenceStore.appStore().load().filter {
                $0.ref == reference || legacyReferences.contains($0.ref)
            }
            available = true
        } catch { available = false; notice = .storageUnavailable }
    }
    private func save() {
        guard available, let skill else { return }
        do {
            try validateSource()
            let store = try NativeEvidenceStore.appStore()
            let entry = try NativeEvidenceRegister.make(skill: skill, kind: kind, proof: proof, reference: reference)
            let next = try store.load() + [entry]
            try store.save(next)
            records = next.filter { $0.ref == reference || legacyReferences.contains($0.ref) }
            proof = ""
            notice = .saved
        } catch { notice = .saveFailure }
    }
}


enum NativeInterviewBank {
    // The first four offsets are persisted draft keys. Append only.
    static func prompts(profile: NativeLearnerProfile?, fr: Bool) -> [String] {
        let specialization: String
        switch profile {
        case .some(.technician): specialization = fr ? "Un utilisateur ne peut plus se connecter. Comment identifies-tu la cause ?" : "A user cannot connect. How do you diagnose the cause?"
        case .some(.developer): specialization = fr ? "Un test échoue après une modification. Comment localises-tu la régression ?" : "A test fails after a change. How do you locate the regression?"
        case .some(.itPro): specialization = fr ? "Un service critique tombe. Comment organises-tu la reprise et la communication ?" : "A critical service goes down. How do you organize recovery and communication?"
        case .some(.cyberSwitch): specialization = fr ? "Une alerte inhabituelle apparaît. Comment vérifies-tu les faits et limites-tu le risque ?" : "An unusual alert appears. How do you verify the facts and limit risk?"
        default: specialization = fr ? "Explique un concept informatique que tu as appris à quelqu’un qui débute." : "Explain an IT concept you learned to a beginner."
        }
        let core = [fr ? "Présente ton parcours et le poste que tu vises." : "Introduce your background and target role.", specialization, fr ? "Décris une réalisation personnelle et une preuve concrète de son résultat." : "Describe a personal project and concrete evidence of its result.", fr ? "Parle d’une difficulté, de ta démarche et de ce que tu as appris." : "Describe a challenge, your approach and what you learned."]

        let scenarios: [String]
        switch profile {
        case .some(.beginner):
            scenarios = [
                fr ? "Comment as-tu vérifié que ton premier dépannage avait fonctionné ?" : "How did you confirm your first fix worked?",
                fr ? "Comment demanderais-tu de l’aide après deux essais infructueux ?" : "How would you ask for help after two failed attempts?",
                fr ? "Explique la différence entre Wi-Fi et accès Internet à un proche." : "Explain the difference between Wi-Fi and Internet access to a relative."
            ]
        case .some(.student):
            scenarios = [
                fr ? "Quelle partie d’un projet collectif as-tu réalisée toi-même ?" : "Which part of a group project did you deliver yourself?",
                fr ? "Comment as-tu appliqué un cours à un problème concret ?" : "How did you apply a lesson to a real problem?",
                fr ? "Que réduirais-tu dans un projet à rendre demain et pourquoi ?" : "What would you cut from a project due tomorrow and why?"
            ]
        case .some(.technician):
            scenarios = [
                fr ? "Un poste est lent depuis hier. Quelles observations consignes-tu avant toute modification ?" : "A workstation has been slow since yesterday. What do you record before making changes?",
                fr ? "Une imprimante partagée est indisponible. Comment détermines-tu combien de personnes sont touchées ?" : "A shared printer is unavailable. How do you establish who is affected?",
                fr ? "Que transmets-tu au niveau 2 pour éviter de refaire le diagnostic ?" : "What do you hand over to tier 2 to avoid repeating diagnostics?"
            ]
        case .some(.developer):
            scenarios = [
                fr ? "Comment rendrais-tu reproductible un bug intermittent ?" : "How would you reproduce an intermittent bug?",
                fr ? "Quel cas limite ajouterais-tu aux tests de ta dernière fonctionnalité ?" : "Which edge case would you test in your latest feature?",
                fr ? "Comment résous-tu un désaccord lors d’une revue de code ?" : "How do you resolve disagreement during code review?"
            ]
        case .some(.itPro):
            scenarios = [
                fr ? "Comment prouves-tu qu’une sauvegarde est restaurable ?" : "How do you demonstrate that a backup can be restored?",
                fr ? "Quels critères déclenchent le retour arrière lors d’une migration ?" : "What criteria trigger rollback during a migration?",
                fr ? "Comment distingues-tu une saturation durable d’un pic isolé ?" : "How do you distinguish sustained saturation from a single spike?"
            ]
        case .some(.cyberSwitch):
            scenarios = [
                fr ? "Comment documentes-tu une alerte sans exposer de données personnelles ?" : "How do you document an alert without exposing personal data?",
                fr ? "Comment expliquerais-tu une demande de droits excessifs à un responsable ?" : "How would you explain an excessive permissions request to a manager?",
                fr ? "Quel acquis de ton ancien métier t’aide à traiter un incident ?" : "Which skill from your previous role helps you handle incidents?"
            ]
        case .none:
            scenarios = [
                fr ? "Comment vérifies-tu une information technique avant de la partager ?" : "How do you verify technical information before sharing it?",
                fr ? "Comment réagis-tu à une consigne ambiguë ?" : "How do you handle unclear instructions?",
                fr ? "Comment documentes-tu un travail pour faciliter sa reprise ?" : "How do you document work for a handover?"
            ]
        }
        return core + scenarios
    }
}

/// Private, account-scoped interview practice. Self-assessment, not AI grading or certification.
private enum InterviewProgress {
    static let actions: [String: (String, String)] = [
        "fr": ("Bilan de l’entretien", "Reprendre cette version"),
        "en": ("Interview summary", "Use this version"),
        "de": ("Gesprächsauswertung", "Diese Version verwenden"),
        "es": ("Resumen de la entrevista", "Usar esta versión"),
        "it": ("Riepilogo del colloquio", "Usa questa versione"),
        "pt": ("Resumo da entrevista", "Usar esta versão"),
        "nl": ("Gespreksoverzicht", "Deze versie gebruiken"),
        "ar": ("ملخص المقابلة", "استخدام هذه النسخة"),
        "hi": ("इंटरव्यू का सारांश", "इस संस्करण का उपयोग करें"),
        "ru": ("Итоги собеседования", "Использовать эту версию"),
        "ja": ("面接の振り返り", "この版を使う"),
        "ko": ("면접 요약", "이 버전 사용"),
        "tr": ("Mülakat özeti", "Bu sürümü kullan"),
        "vi": ("Tổng kết phỏng vấn", "Dùng phiên bản này"),
        "id": ("Ringkasan wawancara", "Gunakan versi ini"),
        "zh-Hans": ("面试总结", "使用此版本"),
    ]
    static func answered(_ drafts: [String: String], profile: NativeLearnerProfile?, questions: [String]) -> Set<Int> {
        let prefix = (profile?.rawValue ?? "general") + "-"
        return Set(questions.indices.filter { index in
            !(drafts[prefix + String(index)] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        })
    }
}

struct NativeInterviewResume: View {
    let language: NativeShellLocale
    let profile: NativeLearnerProfile?
    @AppStorage(NativeAccounts.storageKey("vekaid.native.interviewDraft.v1")) private var saved = ""
    private static let titles = [
        "fr": "Reprendre l’entretien",
        "en": "Resume interview",
        "de": "Interview fortsetzen",
        "es": "Retomar la entrevista",
        "it": "Riprendi il colloquio",
        "pt": "Retomar a entrevista",
        "nl": "Gesprek hervatten",
        "ar": "متابعة المقابلة",
        "hi": "इंटरव्यू जारी रखें",
        "ru": "Продолжить собеседование",
        "ja": "面接練習を再開",
        "ko": "면접 연습 계속하기",
        "tr": "Mülakata devam et",
        "vi": "Tiếp tục phỏng vấn",
        "id": "Lanjutkan wawancara",
        "zh-Hans": "继续模拟面试",
    ]
    var body: some View {
        if !saved.isEmpty, let drafts = try? JSONDecoder().decode([String: String].self, from: Data(saved.utf8)) {
            let questions = NativeInterviewBank.prompts(profile: profile, fr: language.identifier == "fr")
            let answered = InterviewProgress.answered(drafts, profile: profile, questions: questions)
            let prefix = (profile?.rawValue ?? "general") + "-"
            let unfinished = questions.indices.first { !answered.contains($0) }
            let retry = questions.indices.first { drafts[prefix + String($0) + ".previous"] != nil && !answered.contains($0) }
            let needsReview = questions.indices.first { index in
                (0..<3).contains { drafts[prefix + String(index) + ".review." + String($0)] != "yes" }
            }
            if !answered.isEmpty || retry != nil {
                let next = retry ?? unfinished ?? needsReview ?? 0
                let title = unfinished == nil
                    ? (InterviewProgress.actions[language.identifier]?.0 ?? "Interview summary")
                    : (Self.titles[language.identifier] ?? Self.titles["en"]!)
                NavigationLink {
                    NativeInterviewPracticeView(language: language, profile: profile, startAt: next, showSummary: unfinished == nil)
                } label: {
                    NativeProductRoute(title: title + " · \(answered.count)/\(questions.count)", icon: "person.wave.2")
                }.accessibilityIdentifier("native-home-resume-interview")
            }
        }
    }
}

struct NativeInterviewPracticeView: View {
    let language: NativeShellLocale
    @State private var profile: NativeLearnerProfile?
    @AppStorage private var saved: String
    @State private var draftOwner = NativeAccountLoadToken()
    @State private var saveIssue = false
    private let draftKey: String
    @State private var selected = 0
    @State private var showGuide = false
    @State private var summaryFirst: Bool
    init(language: NativeShellLocale, profile: NativeLearnerProfile?, startAt: Int = 0, showSummary: Bool = false) {
        _summaryFirst = State(initialValue: showSummary)
        self.language = language
        _profile = State(initialValue: profile)
        let questions = NativeInterviewBank.prompts(profile: profile, fr: language.identifier == "fr")
        _selected = State(initialValue: questions.indices.contains(startAt) ? startAt : 0)
        let storage = NativeAccounts.storageKey("vekaid.native.interviewDraft.v1")
        draftKey = storage
        _saved = AppStorage(wrappedValue: "", storage)
    }
    private var fr: Bool { language.identifier == "fr" }
    private var prompts: [String] { NativeInterviewBank.prompts(profile: profile, fr: fr) }
    private var completed: Set<Int> {
        InterviewProgress.answered(answers, profile: profile, questions: prompts)
    }
    private var decodedDrafts: [String: String]? {
        if saved.isEmpty { return [:] }
        return try? JSONDecoder().decode([String: String].self, from: Data(saved.utf8))
    }
    private var answers: [String: String] { decodedDrafts ?? [:] }
    private var key: String { (profile?.rawValue ?? "general") + "-" + String(selected) }
    private var response: Binding<String> {
        Binding(get: { answers[key] ?? "" }, set: { value in
            var updated = answers
            updated[key] = String(value.prefix(8000))
            for i in criteria.indices { updated.removeValue(forKey: key + ".review.\(i)") }
            persist(updated)
        })
    }
    private var criteria: [String] {
        fr ? ["Contexte et objectif précis", "Action personnelle expliquée", "Résultat ou vérification concrète"] :
             ["Clear context and goal", "Personal action explained", "Concrete result or verification"]
    }

    private func persist(_ values: [String: String]) {
        let raw = UserDefaults.standard.object(forKey: draftKey)
        guard draftOwner.matchesCurrent(), decodedDrafts != nil,
              (raw == nil && saved.isEmpty) || (raw as? String) == saved,
              let data = try? JSONEncoder().encode(values),
              let string = String(data: data, encoding: .utf8) else { saveIssue = true; return }
        saved = string
        saveIssue = UserDefaults.standard.string(forKey: draftKey) != string
    }

    private func checked(_ index: Int) -> Binding<Bool> {
        let field = key + ".review.\(index)"
        return Binding(get: { answers[field] == "yes" }, set: { value in
            var values = answers
            values[field] = value ? "yes" : nil
            persist(values)
        })
    }

    private var followUp: String {
        if selected == 1 {
            switch profile {
            case .technician: return fr ? "Sur Windows, comment distingues-tu un problème de réseau d’un compte verrouillé ? Que dis-tu à l’utilisateur ?" : "On Windows, how do you distinguish a network issue from a locked account? What do you tell the user?"
            case .developer: return fr ? "Quel test reproductible aurait détecté cette régression ?" : "What repeatable test would have caught this regression?"
            case .itPro: return fr ? "Comment confirmes-tu le rétablissement du service ?" : "How do you verify service recovery?"
            case .cyberSwitch: return fr ? "Quels éléments justifient une escalade ?" : "What evidence warrants escalation?"
            default: break
            }
        }
        if !checked(0).wrappedValue { return fr ? "Quel était l’objectif et quelle contrainte as-tu rencontrée ?" : "What was your goal and what constrained you?" }
        if !checked(1).wrappedValue { return fr ? "Quelle décision as-tu prise personnellement et pourquoi ?" : "What decision did you make yourself and why?" }
        return fr ? "Comment une autre personne pourrait-elle vérifier ton résultat ?" : "How could another person verify your result?"
    }

    @State private var exerciseStatus = ""
    private var exercise: String {
        if !checked(0).wrappedValue {
            return fr ? "En deux phrases, nomme le problème, la personne concernée et le résultat attendu." : "In two sentences, name the problem, who was affected and the desired outcome."
        }
        if !checked(1).wrappedValue {
            return fr ? "Remplace les généralités par une action que tu as menée. Explique pourquoi tu as choisi cette action." : "Replace generalities with one action you took. Explain why you chose it."
        }
        if !checked(2).wrappedValue {
            return fr ? "Ajoute une vérification concrète avant et après ton intervention. Si le résultat est inconnu, précise ce que tu contrôlerais." : "Add a before-and-after check. If the result is unknown, describe what you would verify."
        }
        return fr ? "Reformule en une minute, puis réponds à la relance sans lire ton texte." : "Rehearse in one minute, then answer the follow-up without reading."
    }

    private var practiceActions: some View {
        Group {
            Text(exercise).font(.subheadline)
            NavigationLink {
                AcademyView(preselectingCybersecurity: profile == .cyberSwitch)
            } label: { Label(fr ? "Réviser dans Academy" : "Review in Academy", systemImage: "graduationcap") }
            Button(fr ? "Garder l’exercice sans ma réponse dans Second Brain" : "Save exercise without my answer to Second Brain") {
                guard draftOwner.matchesCurrent(), decodedDrafts != nil, !saveIssue else { return }
                let step = criteria.indices.first(where: { !checked($0).wrappedValue }) ?? criteria.count
                do {
                    let result = try NativeWorkspaceCapture.capture(id: "interview-" + key + "-" + String(step),
                        title: (fr ? "Entretien · " : "Interview · ") + prompts[selected],
                        body: [prompts[selected], followUp, exercise].joined(separator: "\n\n"))
                    exerciseStatus = result == .saved ? (fr ? "Exercice enregistré." : "Exercise saved.") : (fr ? "Exercice déjà enregistré." : "Exercise already saved.")
                } catch { exerciseStatus = fr ? "Vérifie la corbeille et le stockage." : "Check trash and storage." }
            }.disabled(!completed.contains(selected))
            if !exerciseStatus.isEmpty { Text(exerciseStatus).font(.footnote) }
        }.onChange(of: key + exercise) { _ in exerciseStatus = "" }
    }

    // Local wording cues only. Never infer proficiency or change checked criteria.
    private var wordingFeedback: [String] {
        let drafts = answers
        func words(_ value: String) -> [String] {
            value.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        }
        let current = words(drafts[key] ?? "")
        guard !current.isEmpty else { return [] }
        let prefix = (profile?.rawValue ?? "general") + "-"
        var tips: [String] = []
        if current.count >= 8, let other = prompts.indices.first(where: {
            $0 != selected && words(drafts[prefix + String($0)] ?? "") == current
        }) {
            tips.append(fr ? "Même formulation qu’à la question \(other + 1). Quel détail répond spécifiquement à cette question ?"
                           : "Same wording as question \(other + 1). Which detail answers this particular question?")
        }
        let terms = Set(current)
        if !terms.isDisjoint(with: ["nous", "we", "our", "notre", "équipe", "team"]),
           terms.isDisjoint(with: ["je", "j", "mon", "ma", "i", "my"]) {
            tips.append(fr ? "Tu évoques une équipe. Précise une décision que tu as prise et ce qu’un collègue a fait ensuite."
                           : "You mention a team. Describe a decision you made and what a teammate did next.")
        }
        if current.count < 25 {
            tips.append(fr ? "Développe un point avec un exemple réel. Quel signe t’a permis de vérifier le résultat ?"
                           : "Expand one point with a real example. What did you observe to verify the result?")
        } else if current.count > 180 {
            tips.append(fr ? "Pour l’oral, garde une seule difficulté, ton action et sa conséquence. Réserve les détails à la relance."
                           : "For a spoken answer, keep one challenge, your action and its outcome. Save details for the follow-up.")
        }
        if let prior = drafts[key + ".previous"], words(prior) == current {
            tips.append(fr ? "Le texte reprend la version précédente. Essaie une autre explication de ton choix technique."
                           : "This repeats the previous version. Try explaining your technical choice another way.")
        }
        return tips
    }

    private var review: some View {
        Section(fr ? "Bilan personnel" : "Self-review") {
            ForEach(wordingFeedback, id: \.self) { tip in
                Label(tip, systemImage: "text.bubble").font(.subheadline)
            }
            Text(fr ? "Relis ta réponse et coche uniquement ce que tu peux montrer dans le texte. Toute modification réinitialise ces trois critères." : "Check only what you can point to in the answer. Editing resets these three criteria.")
                .font(.footnote)
            ForEach(criteria.indices, id: \.self) { i in
                Toggle(criteria[i], isOn: checked(i)).disabled(!completed.contains(selected))
            }
            Text(followUp).font(.headline)
            practiceActions
            if let previous = answers[key + ".previous"] {
                DisclosureGroup(fr ? "Comparer avec ma réponse précédente" : "Compare with previous answer") {
                    Text(verbatim: previous).textSelection(.enabled).privacySensitive()
                    Button(InterviewProgress.actions[language.identifier]?.1 ?? "Use this version") {
                        guard draftOwner.matchesCurrent(), !saveIssue, var values = decodedDrafts,
                              values[key + ".previous"] == previous else { return }
                        let current = values[key] ?? ""
                        values[key] = previous
                        values[key + ".previous"] = current.isEmpty ? nil : current
                        for i in criteria.indices { values.removeValue(forKey: key + ".review.\(i)") }
                        persist(values)
                    }
                    .disabled(saveIssue || previous == answers[key])
                    .accessibilityIdentifier("interview-restore-previous")
                }
            }
            Button(fr ? "Conserver cette version et réessayer" : "Keep this version and retry") {
                var values = answers
                values[key + ".previous"] = values[key]
                values.removeValue(forKey: key)
                for i in criteria.indices { values.removeValue(forKey: key + ".review.\(i)") }
                persist(values)
            }.disabled(!completed.contains(selected))
        }
    }

    @State private var planStatus = ""
    private var planIdentity: String {
        let role = profile?.rawValue ?? "general"
        let values = answers
        let answered = completed
        let states = prompts.indices.map { index -> String in
            guard answered.contains(index) else { return "x" }
            let base = role + "-" + String(index) + ".review."
            return criteria.indices.map { values[base + String($0)] == "yes" ? "1" : "0" }.joined()
        }
        return "interview-plan-" + role + "-" + (fr ? "fr" : "en") + "-" + states.joined(separator: "-")
    }

    private func storePracticePlan() {
        guard draftOwner.matchesCurrent(), decodedDrafts != nil, !saveIssue, !completed.isEmpty else { return }
        let role = profile?.name(language.identifier) ?? (fr ? "Général" : "General")
        do {
            let outcome = try NativeWorkspaceCapture.capture(id: planIdentity,
                title: (fr ? "Révision entretien · " : "Interview practice · ") + role, body: revisionPlan)
            let saved = outcome == .saved
            planStatus = fr
                ? (saved ? "Plan enregistré." : "Plan déjà enregistré.") + " Ouvre Second Brain → Entretiens pour le transformer en mission."
                : (saved ? "Plan saved." : "Plan already saved.") + " Open Second Brain → Interviews to turn it into a mission."
        } catch {
            planStatus = fr ? "Copie impossible. Vérifie la corbeille et le stockage." : "Unable to save. Check trash and storage."
        }
    }

    private var revisionPlan: String {
        let role = profile?.name(language.identifier) ?? (fr ? "Général" : "General")
        let prefix = (profile?.rawValue ?? "general") + "-"
        let values = answers
        let answered = completed
        let questions = prompts
        let rows = questions.indices.map { index -> String in
            let missing = criteria.indices.compactMap { criterion -> String? in
                values[prefix + String(index) + ".review." + String(criterion)] == "yes" ? nil : criteria[criterion]
            }
            let action: String
            if !answered.contains(index) { action = fr ? "Rédiger une première réponse" : "Draft an answer" }
            else if missing.isEmpty { action = fr ? "Répéter sans notes en une minute" : "Rehearse in one minute without notes" }
            else { action = missing.joined(separator: " · ") }
            return "\(index + 1). \(questions[index])\n→ " + action
        }
        let title = fr ? "Plan de révision personnel" : "Personal practice plan"
        return ([title + " · " + role, "\(answered.count) / \(questions.count)"] + rows).joined(separator: "\n\n")
    }

    private func summary(_ reader: ScrollViewProxy) -> some View {
        Section(fr ? "Bilan de la simulation" : "Session summary") {
            let values = answers
            let answered = completed
            let prefix = (profile?.rawValue ?? "general") + "-"
            Text(fr ? "Auto-évaluation, sans note de recrutement. Sélectionne une question pour la retravailler." : "Self-assessment without a hiring score. Select a question to revise it.")
                .font(.footnote)
            Button(action: storePracticePlan) {
                Label(fr ? "Garder le plan dans Second Brain" : "Save plan to Second Brain", systemImage: "bookmark")
            }
            .disabled(answered.isEmpty || saveIssue || decodedDrafts == nil)
            .onChange(of: planIdentity) { _ in planStatus = "" }
            if !planStatus.isEmpty { Text(planStatus).font(.footnote) }
            ShareLink(item: revisionPlan) {
                Label(fr ? "Partager le plan de révision" : "Share practice plan", systemImage: "square.and.arrow.up")
            }
            Text(fr ? "Le plan contient le profil, les questions et les points à retravailler. Tes réponses restent privées." : "The plan includes the role, questions and practice priorities. Your answers stay private.").font(.footnote)
            ForEach(prompts.indices, id: \.self) { i in
                let missing = criteria.indices.filter { values[prefix + String(i) + ".review." + String($0)] != "yes" }
                Button {
                    selected = i
                    showGuide = false
                    reader.scrollTo("interview-question", anchor: .top)
                } label: {
                    VStack(alignment: .leading) {
                        Text(prompts[i]).font(.subheadline.bold())
                        if !answered.contains(i) { Text(fr ? "À rédiger" : "To answer") }
                        else if let first = missing.first {
                            Text((fr ? "À vérifier · " : "Check · ") + criteria[first])
                        } else { Text(fr ? "Trois critères confirmés par toi" : "You confirmed all three criteria") }
                    }
                }
            }
        }
    }

    var body: some View {
        ScrollViewReader { reader in
        VEKAIDSignatureList(editorial: true) {
            if summaryFirst && !completed.isEmpty { summary(reader) }
            Section {
                if decodedDrafts == nil || saveIssue {
                    Text(fr ? "Enregistrement impossible. Les données existantes sont conservées. Rouvre l’entretien avant de continuer." : "Unable to save. Existing data was preserved. Reopen the interview before continuing.")
                        .foregroundStyle(.secondary)
                }
                Text(fr ? "Entraîne-toi avant un entretien" : "Practice before an interview").font(.title2.bold())
                Text(fr ? "Tes réponses restent dans ton espace sur cet appareil. Utilise des faits, pas des compétences inventées." : "Answers stay in your space on this device. Use facts rather than invented skills.").foregroundStyle(.secondary)
                Picker(fr ? "Profil de simulation" : "Practice profile", selection: $profile) {
                    Text(fr ? "Général" : "General").tag(nil as NativeLearnerProfile?)
                    ForEach(NativeLearnerProfile.allCases) { role in
                        Text(role.name(language.identifier)).tag(Optional(role))
                    }
                }.onChange(of: profile) { _ in selected = 0; showGuide = false; summaryFirst = false }
                let written = completed
                Text(fr ? "\(written.count) réponses sur \(prompts.count)" : "\(written.count) of \(prompts.count) answered")
                Menu(fr ? "Choisir une question" : "Choose a question") {
                    ForEach(prompts.indices, id: \.self) { index in
                        Button {
                            selected = index
                            showGuide = false
                        } label: {
                            Label(prompts[index], systemImage: written.contains(index) ? "checkmark.circle" : "circle")
                        }
                    }
                }
                Text(prompts[selected]).font(.headline).id("interview-question")
                TextEditor(text: response).frame(minHeight: 180).privacySensitive()
                    .accessibilityLabel(prompts[selected]).disabled(decodedDrafts == nil || saveIssue)
                Button(fr ? "Conseils pour structurer la réponse" : "Tips to structure your answer") { showGuide.toggle() }
                if showGuide {
                    Text(fr ? "Situation : le contexte. Tâche : ton objectif. Action : ce que tu as réellement fait. Résultat : un résultat mesurable ou vérifiable, puis ce que tu ferais autrement." : "Situation: context. Task: your goal. Action: what you actually did. Result: a measurable or verifiable result, then what you would change.")
                        .font(.subheadline)
                }
                HStack {
                    Button(fr ? "Précédent" : "Previous") { selected -= 1; showGuide = false }.disabled(selected == 0)
                    Spacer()
                    Text("\(selected + 1) / \(prompts.count)").font(.caption.monospacedDigit())
                    Spacer()
                    Button(fr ? "Suivant" : "Next") { selected += 1; showGuide = false }.disabled(selected + 1 == prompts.count)
                }.buttonStyle(.borderless)
            }
            if !completed.isEmpty || answers[key + ".previous"] != nil {
                review
                if !summaryFirst || completed.isEmpty { summary(reader) }
            }
        }
        }.navigationTitle(fr ? "Entretiens" : "Interviews")
    }
}
