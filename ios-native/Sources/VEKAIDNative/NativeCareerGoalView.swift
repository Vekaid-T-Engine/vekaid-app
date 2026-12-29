import SwiftUI

struct NativeCareerGoal: Codable, Identifiable {
    let id: UUID
    let title: String
    let target: Date
    let minutesPerWeek: Int
    let skills: [NativeSkill]
    let createdAt: Date
}

struct NativeCareerPlan: Codable {
    var version = 1
    var active: NativeCareerGoal?
    var archives: [NativeCareerGoal] = []
}

enum NativeCareerPlanStore {
    private static func url() throws -> URL {
        try NativeAccounts.personalFolder("VEKAID-Local").appendingPathComponent("career-plan-v1.json")
    }
    private static func validate(_ plan: NativeCareerPlan) throws {
        let goals = plan.archives + [plan.active].compactMap { $0 }
        guard plan.version == 1, plan.archives.count <= 100,
              Set(goals.map(\.id)).count == goals.count,
              goals.allSatisfy({ !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                $0.title.utf16.count <= 200 && (15...600).contains($0.minutesPerWeek) &&
                (1...3).contains($0.skills.count) && Set($0.skills).count == $0.skills.count &&
                $0.target.timeIntervalSinceReferenceDate.isFinite && $0.createdAt.timeIntervalSinceReferenceDate.isFinite })
        else { throw NativeWorkspace.Rejection.schema }
    }

    static func load() throws -> NativeCareerPlan {
        do {
            let data = try NativeWorkspace.boundedRead(url())
            let plan = try JSONDecoder().decode(NativeCareerPlan.self, from: data)
            try validate(plan)
            return plan
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return NativeCareerPlan()
        }
    }
    static func save(_ plan: NativeCareerPlan) throws {
        try validate(plan)
        let path = try url()
        try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        let bytes = try JSONEncoder().encode(plan)
        #if os(iOS)
        try bytes.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try bytes.write(to: path, options: [.atomic])
        #endif
    }
}

struct NativeCareerGoalView: View {
    let language: NativeShellLocale
    @State private var plan = NativeCareerPlan()
    @State private var evidence: [NativeSkillEvidence] = []
    @State private var title = ""
    @State private var target = Date().addingTimeInterval(30 * 86400)
    @State private var minutes = 60
    @State private var skills = Set<NativeSkill>()
    @State private var loaded = false
    @State private var evidenceAvailable = false
    @State private var editing = false
    @State private var error = false
    @State private var confirmDelete = false

    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private func skillTitle(_ skill: NativeSkill) -> String { NativeSkillEvidenceCopy.skillTitle(skill, language) }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            if !loaded && !error { ProgressView() }
            if error { Text(tr("Enregistrement ou lecture impossible", "Unable to save or read")).foregroundStyle(.secondary) }
            if loaded {
                if let active = plan.active, !editing {
                    let documented = Set(evidence.map(\.skill))
                    let missing = active.skills.filter { !documented.contains($0) }
                    Section {
                        Text(verbatim: active.title).font(.title2.bold())
                        Text(active.target.formatted(.dateTime.year().month().day().locale(language.locale)))
                        Text(tr("\(active.minutesPerWeek) min par semaine", "\(active.minutesPerWeek) min per week")).font(.subheadline)
                        if !evidenceAvailable {
                            Text(tr("Registre indisponible : aucune progression calculée.", "Evidence register unavailable: progress not calculated.")).foregroundStyle(.secondary)
                        } else {
                            ForEach(active.skills) { skill in
                                Label(skillTitle(skill) + " · " + (documented.contains(skill) ? tr("Résultat déclaré", "Self-reported outcome") : tr("À documenter", "To document")),
                                      systemImage: documented.contains(skill) ? "doc.text" : "circle")
                            }
                        }
                    }
                    Section {
                        if !evidenceAvailable {
                            Button(tr("Relire le registre", "Reload evidence")) { reload() }
                        } else if let next = missing.first {
                            NavigationLink { NativeSkillEvidenceView(language: language) } label: {
                                Label(tr("Documenter : ", "Document: ") + skillTitle(next), systemImage: "doc.badge.plus")
                            }
                            Text(tr("Si tu n’as pas encore obtenu de résultat, pratique d’abord. N’invente pas de preuve.", "If you have not achieved an outcome yet, practice first. Do not invent evidence.")).font(.footnote).foregroundStyle(.secondary)
                        } else {
                            NavigationLink { NativePortfolioView(language: language, records: evidence.filter { active.skills.contains($0.skill) }) } label: {
                                Label(tr("Préparer mon portfolio", "Prepare my portfolio"), systemImage: "person.text.rectangle")
                            }
                        }
                    } header: { Text(tr("Aujourd’hui", "Today")) }
                    Section {
                        NavigationLink { AcademyView() } label: { Label("Academy", systemImage: "graduationcap") }
                        NavigationLink { NativeWorkspaceView(language: language) } label: { Label("Workspace", systemImage: "tray.full") }
                        Button(tr("Modifier le cap", "Edit goal")) { beginEditing(active) }
                        Button(tr("Archiver le cap", "Archive goal")) { archive(active) }
                        Button(tr("Supprimer le cap", "Delete goal"), role: .destructive) { confirmDelete = true }
                    }
                } else {
                    Section {
                        TextField(tr("Objectif : alternance, certification, projet…", "Goal: internship, certification, project…"), text: $title)
                        DatePicker(tr("Date cible", "Target date"), selection: $target, displayedComponents: .date)
                        Stepper(tr("\(minutes) min par semaine", "\(minutes) min per week"), value: $minutes, in: 15...600, step: 15)
                        ForEach(NativeSkill.allCases) { skill in
                            Button {
                                if skills.contains(skill) { skills.remove(skill) }
                                else if skills.count < 3 { skills.insert(skill) }
                            } label: {
                                Label(skillTitle(skill), systemImage: skills.contains(skill) ? "checkmark.circle.fill" : "circle")
                            }.disabled(!skills.contains(skill) && skills.count >= 3)
                        }
                        Button(tr("Enregistrer", "Save"), action: save)
                            .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || title.utf16.count > 200 || skills.isEmpty)
                        if plan.active != nil { Button(tr("Annuler", "Cancel")) { editing = false } }
                    } header: { Text(tr("Mon cap · 1 à 3 compétences", "My goal · 1 to 3 skills")) }
                }
                if !plan.archives.isEmpty {
                    Section {
                        ForEach(plan.archives.reversed()) { goal in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: goal.title)
                                Text(goal.target.formatted(.dateTime.year().month().day().locale(language.locale))).font(.caption)
                            }
                        }
                        Button(tr("Effacer les archives", "Clear archives"), role: .destructive) {
                            clearArchives()
                        }
                    } header: { Text(tr("Archives", "Archives")) }
                }
            }
        }
        .navigationTitle(tr("Cap professionnel", "Career goal"))
        .task { reload() }
        .onAppear { if loaded { reload() } }
        .confirmationDialog(tr("Supprimer ce cap ?", "Delete goal?"), isPresented: $confirmDelete) {
            Button(tr("Supprimer", "Delete"), role: .destructive) {
                guard let active = plan.active else { return }
                mutate { if $0.active?.id == active.id { $0.active = nil } else { throw NativeWorkspace.Rejection.changed } }
            }
        }
    }

    private func reload() {
        do { plan = try NativeCareerPlanStore.load(); loaded = true; error = false }
        catch { self.error = true; loaded = false }
        do { evidence = try NativeEvidenceStore.appStore().load(); evidenceAvailable = true }
        catch { evidenceAvailable = false; evidence = [] }
    }
    private func beginEditing(_ goal: NativeCareerGoal) {
        title = goal.title; target = goal.target; minutes = goal.minutesPerWeek; skills = Set(goal.skills)
        editing = true
    }
    private func save() {
        let base = plan.active
        let goal = NativeCareerGoal(id: base?.id ?? UUID(), title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                                    target: target, minutesPerWeek: minutes, skills: NativeSkill.allCases.filter { skills.contains($0) },
                                    createdAt: base?.createdAt ?? Date())
        mutate {
            guard $0.active?.id == base?.id else { throw NativeWorkspace.Rejection.changed }
            $0.active = goal
        }
    }
    private func archive(_ goal: NativeCareerGoal) {
        mutate {
            guard $0.active?.id == goal.id, $0.archives.count < 100 else { throw NativeWorkspace.Rejection.changed }
            $0.archives.append(goal); $0.active = nil
        }
    }
    private func clearArchives() { mutate { $0.archives = [] } }
    private func mutate(_ operation: (inout NativeCareerPlan) throws -> Void) {
        do {
            var fresh = try NativeCareerPlanStore.load()
            try operation(&fresh)
            try NativeCareerPlanStore.save(fresh)
            plan = fresh; editing = false; error = false
            if fresh.active == nil { title = ""; skills = [] }
        } catch { self.error = true }
    }
}
