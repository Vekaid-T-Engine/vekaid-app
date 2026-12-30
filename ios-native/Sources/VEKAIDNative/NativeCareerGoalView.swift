import SwiftUI

struct NativeCareerGoal: Codable, Identifiable {
    let id: UUID
    let title: String
    let target: Date
    let minutesPerWeek: Int
    let skills: [NativeSkill]
    let createdAt: Date
}

struct NativeCareerWeek: Codable, Identifiable {
    let goalID: UUID
    let week: String
    let milestone: String
    let actualMinutes: Int
    let outcome: String
    let completed: Bool
    var id: String { goalID.uuidString + ":" + week }
}

struct NativeCareerPlan: Codable {
    var version = 1
    var active: NativeCareerGoal?
    var archives: [NativeCareerGoal] = []
    // Optional for previously saved v1 plans; missing means no weekly check-ins yet.
    var checkIns: [NativeCareerWeek]? = nil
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
        let weeks = plan.checkIns ?? []
        let goalIDs = Set(goals.map(\.id))
        guard weeks.count <= 260, Set(weeks.map(\.id)).count == weeks.count,
              weeks.allSatisfy({ goalIDs.contains($0.goalID) && $0.week.count <= 12 &&
                (0...10_080).contains($0.actualMinutes) && $0.milestone.utf16.count <= 300 &&
                $0.outcome.utf16.count <= 1200 && (!$0.completed || !$0.outcome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) })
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
                        NavigationLink { NativeCareerWeekView(language: language, goal: active) } label: {
                            Label(tr("Objectif et bilan de la semaine", "Weekly milestone and review"), systemImage: "calendar.badge.checkmark")
                        }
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
        .onChange(of: plan.active?.id) { _ in confirmDelete = false }
        .confirmationDialog(tr("Supprimer ce cap ?", "Delete goal?"), isPresented: $confirmDelete) {
            Button(tr("Supprimer", "Delete"), role: .destructive) {
                guard let active = plan.active else { return }
                mutate { if $0.active?.id == active.id { $0.active = nil; $0.checkIns?.removeAll { $0.goalID == active.id } } else { throw NativeWorkspace.Rejection.changed } }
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
    private func clearArchives() { mutate { plan in
        let ids = Set(plan.archives.map(\.id)); plan.archives = []
        plan.checkIns?.removeAll { ids.contains($0.goalID) }
    } }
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


/// The weekly report is based on user-declared time and real register entries, not fabricated progress.
private struct NativeCareerWeekView: View {
    let language: NativeShellLocale
    let goal: NativeCareerGoal
    @State private var selectedWeek = Date()
    @State private var milestone = ""
    @State private var minutes = 0
    @State private var outcome = ""
    @State private var completed = false
    @State private var saved: NativeCareerWeek?
    @State private var histories: [NativeCareerWeek] = []
    @State private var evidence: [NativeSkillEvidence]?
    @State private var message: String?
    private func tr(_ f: String, _ e: String) -> String { language.identifier == "fr" ? f : e }
    private func weekID(_ date: Date) -> String {
        let calendar = Calendar(identifier: .iso8601)
        return String(format: "%04d-W%02d", calendar.component(.yearForWeekOfYear, from: date), calendar.component(.weekOfYear, from: date))
    }
    private var selectedID: String { weekID(selectedWeek) }
    private var report: String {
        guard let saved else { return "" }
        let title = tr("Bilan professionnel", "Career review")
        let status = saved.completed ? tr("Déclaré terminé", "Self-reported complete") : tr("En cours", "In progress")
        return [title + " · " + saved.week, goal.title, tr("Objectif : ", "Milestone: ") + saved.milestone,
                tr("Temps déclaré : ", "Self-reported time: ") + String(saved.actualMinutes) + " / " + String(goal.minutesPerWeek) + " min",
                status, tr("Résultat : ", "Outcome: ") + saved.outcome,
                tr("Ce bilan est déclaratif, pas une certification.", "This review is self-reported, not a certification.")].joined(separator: "\n")
    }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(goal.title).font(.title2.bold())
                DatePicker(tr("Semaine", "Week"), selection: $selectedWeek, in: ...Date(), displayedComponents: .date)
                Text(selectedID).font(.caption.monospacedDigit())
                TextField(tr("Mon jalon concret", "My concrete milestone"), text: $milestone)
                Stepper(tr("Temps réel déclaré", "Actual time reported") + ": " + String(minutes) + " min", value: $minutes, in: 0...10_080, step: 15)
                ProgressView(value: Double(min(minutes, goal.minutesPerWeek)), total: Double(goal.minutesPerWeek))
                Text(tr("Résultat et prochaine action", "Outcome and next action")).font(.headline)
                TextEditor(text: $outcome).frame(minHeight: 110)
                Toggle(tr("J’ai obtenu le résultat prévu", "I achieved the intended outcome"), isOn: $completed)
                Button(tr("Enregistrer le bilan", "Save review")) { save() }
                    .disabled(milestone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || milestone.utf16.count > 300 || outcome.utf16.count > 1200 || (completed && outcome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
                if let message { Text(message).font(.footnote).foregroundStyle(.secondary) }
                if saved != nil { ShareLink(item: report) { Label(tr("Partager le bilan enregistré", "Share saved review"), systemImage: "square.and.arrow.up") } }
            }
            Section(tr("Compétences à documenter", "Skills to document")) {
                if let evidence {
                    let documented = Set(evidence.map(\.skill))
                    ForEach(goal.skills) { skill in
                        Label(NativeSkillEvidenceCopy.skillTitle(skill, language) + " · " +
                              (documented.contains(skill) ? tr("Preuve déclarée", "Self-reported evidence") : tr("À pratiquer", "To practice")),
                              systemImage: documented.contains(skill) ? "doc.text" : "circle")
                    }
                } else { Text(tr("Registre indisponible", "Evidence unavailable")).foregroundStyle(.secondary) }
                NavigationLink { NativeSkillEvidenceView(language: language) } label: {
                    Label(tr("Ouvrir le registre", "Open evidence register"), systemImage: "doc.text")
                }
            }
            if !histories.isEmpty {
                Section(tr("Bilans précédents", "Previous reviews")) {
                    ForEach(histories.filter { $0.week != selectedID }.sorted { $0.week > $1.week }) { entry in
                        VStack(alignment: .leading) {
                            Text(entry.week).font(.caption)
                            Text(entry.milestone)
                            Text(String(entry.actualMinutes) + " min · " + (entry.completed ? tr("Terminé (déclaré)", "Complete (reported)") : tr("En cours", "In progress"))).font(.footnote)
                        }
                    }
                }
            }
        }.navigationTitle(tr("Bilan de la semaine", "Weekly review"))
            .task { reload() }
            .onChange(of: selectedID) { _ in reload() }
    }
    private func reload() {
        do {
            let plan = try NativeCareerPlanStore.load()
            histories = (plan.checkIns ?? []).filter { $0.goalID == goal.id }
            saved = histories.first { $0.week == selectedID }
            milestone = saved?.milestone ?? ""; minutes = saved?.actualMinutes ?? 0
            outcome = saved?.outcome ?? ""; completed = saved?.completed ?? false; message = nil
        } catch { message = tr("Lecture impossible.", "Could not load review.") }
        evidence = try? NativeEvidenceStore.appStore().load()
    }
    private func save() {
        do {
            let entry = NativeCareerWeek(goalID: goal.id, week: selectedID,
                milestone: milestone.trimmingCharacters(in: .whitespacesAndNewlines), actualMinutes: minutes,
                outcome: outcome.trimmingCharacters(in: .whitespacesAndNewlines), completed: completed)
            var plan = try NativeCareerPlanStore.load()
            guard plan.active?.id == goal.id else { throw NativeWorkspace.Rejection.changed }
            var weeks = plan.checkIns ?? []
            weeks.removeAll { $0.id == entry.id }
            weeks.append(entry)
            plan.checkIns = weeks
            try NativeCareerPlanStore.save(plan)
            reload()
            message = tr("Bilan enregistré sur cet appareil.", "Review saved on this device.")
        } catch { message = tr("Enregistrement impossible.", "Could not save review.") }
    }
}
