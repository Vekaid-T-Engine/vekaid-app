#if os(iOS)
import SwiftUI

/// A shooting plan is independent of mission tracking. No generated footage or external service.
private struct NativeStoryboard: Codable, Identifiable, Equatable {
    struct Shot: Codable, Identifiable, Equatable {
        var id = UUID()
        var seconds = 5
        var framing = "medium"
        var visual = ""
        var narration = ""
        var sound = ""
    }
    var id = UUID()
    var title = ""
    var shots: [Shot] = [Shot()]
    var totalSeconds: Int { shots.reduce(0) { $0 + $1.seconds } }
    var valid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && title.utf16.count <= 120 &&
        (1...40).contains(shots.count) && Set(shots.map(\.id)).count == shots.count &&
        shots.allSatisfy { (1...120).contains($0.seconds) &&
            ["wide", "medium", "close", "detail", "screen"].contains($0.framing) &&
            $0.visual.utf16.count <= 1000 && $0.narration.utf16.count <= 1000 && $0.sound.utf16.count <= 500 }
    }
}

private enum NativeStoryboardStore {
    static func url() throws -> URL {
        try NativeAccounts.personalFolder("VEKAID-Local").appendingPathComponent("studio-storyboards-v1.json")
    }
    static func read(_ url: URL) throws -> [NativeStoryboard] {
        do {
            let bytes = try NativeWorkspace.boundedRead(url)
            guard bytes.count <= 2_000_000 else { throw NativeWorkspace.Rejection.size }
            let values = try JSONDecoder().decode([NativeStoryboard].self, from: bytes)
            guard values.count <= 20, Set(values.map(\.id)).count == values.count,
                  values.allSatisfy(\.valid) else { throw NativeWorkspace.Rejection.schema }
            return values
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return []
        }
    }
    static func write(_ values: [NativeStoryboard], at url: URL, expected: [NativeStoryboard]) throws {
        guard try self.url() == url, try read(url) == expected,
              values.count <= 20, Set(values.map(\.id)).count == values.count,
              values.allSatisfy(\.valid) else { throw NativeWorkspace.Rejection.changed }
        let bytes = try JSONEncoder().encode(values)
        guard bytes.count <= 2_000_000 else { throw NativeWorkspace.Rejection.size }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try bytes.write(to: url, options: [.atomic, .completeFileProtection])
    }
}

struct NativeStudioStoryboardView: View {
    let language: NativeShellLocale
    @State private var projects: [NativeStoryboard] = []
    @State private var scope: URL?
    @State private var loaded = false
    @State private var notice = ""
    @State private var deletion: NativeStoryboard?
    @State private var newPlan = NativeStoryboard()
    @State private var savedTitle = ""
    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Découpe ton scénario en plans, règle leur durée et prépare le tournage. Tu peux conserver plusieurs projets et partager le plan de production.", "Split your script into shots, set their duration and prepare filming. Save several projects and share the shooting plan."))
                    .font(.subheadline).foregroundStyle(.secondary)
                if loaded {
                    NavigationLink {
                        NativeStoryboardEditor(language: language, initial: newPlan, creating: true, saveCopy: { save($0, replacing: nil) }) { value in
                            save(value, replacing: nil)
                        }
                    } label: {
                        Label(tr("Nouveau storyboard", "New storyboard"), systemImage: "plus.rectangle.on.rectangle")
                    }.disabled(projects.count >= 20)
                }
                if !notice.isEmpty { Text(notice).font(.footnote) }
            }
            if !savedTitle.isEmpty {
                Label(tr("Storyboard enregistré · ", "Storyboard saved · ") + savedTitle, systemImage: "checkmark.circle.fill")
                    .accessibilityIdentifier("storyboard-saved")
            }
            Section(tr("Mes storyboards", "My storyboards")) {
                if loaded && projects.isEmpty {
                    Text(tr("Aucun storyboard", "No storyboards")).foregroundStyle(.secondary)
                }
                ForEach(projects) { project in
                    HStack {
                        NavigationLink {
                            NativeStoryboardEditor(language: language, initial: project, creating: false, saveCopy: { save($0, replacing: nil) }) { value in
                                save(value, replacing: project)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: project.title).font(.headline)
                                Text(tr("\(project.shots.count) plans · \(project.totalSeconds) s", "\(project.shots.count) shots · \(project.totalSeconds) s")).font(.caption)
                            }
                        }
                        Button(role: .destructive) { deletion = project } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless).accessibilityLabel(tr("Supprimer", "Delete"))
                    }
                    NavigationLink {
                        NativeVideoAssemblyView(language: language, projectID: project.id, plan: project.shots.map { shot in
                            NativeVideoAssemblyView.ScenePlan(id: shot.id, visual: shot.visual, dialogue: shot.narration, sound: shot.sound, seconds: shot.seconds)
                        })
                    } label: {
                        Label(tr("Monter les vidéos · ", "Edit clips · ") + project.title, systemImage: "film")
                    }
                }
            }
        }
        .navigationTitle(tr("Storyboards", "Storyboards"))
        .onAppear { reload() }
        .alert(tr("Supprimer ce storyboard ?", "Delete this storyboard?"), isPresented: Binding(
            get: { deletion != nil }, set: { if !$0 { deletion = nil } }
        ), presenting: deletion) { project in
            Button(tr("Supprimer", "Delete"), role: .destructive) { remove(project) }
            Button(tr("Annuler", "Cancel"), role: .cancel) { deletion = nil }
        } message: { project in
            Text(project.title + tr(" · Le montage et ses copies locales seront aussi supprimés. Les originaux restent intacts.", " · Its timeline and local copies will also be deleted. Originals are unaffected."))
        }
    }

    private func reload() {
        do {
            let url = try NativeStoryboardStore.url()
            projects = try NativeStoryboardStore.read(url); scope = url; loaded = true; notice = ""
        } catch {
            projects = []; scope = nil; loaded = false
            notice = tr("Données indisponibles. Aucun fichier n’a été écrasé.", "Data unavailable. No file was overwritten.")
        }
    }
    private func save(_ value: NativeStoryboard, replacing original: NativeStoryboard?) -> Bool {
        guard let scope, loaded, value.valid else { return false }
        var next = projects
        if let original {
            guard let i = next.firstIndex(of: original), original.id == value.id else { return false }
            next[i] = value
        } else {
            guard !next.contains(where: { $0.id == value.id }), next.count < 20 else { return false }
            next.insert(value, at: 0)
        }
        do {
            try NativeStoryboardStore.write(next, at: scope, expected: projects)
            projects = next; savedTitle = value.title; newPlan = NativeStoryboard(); return true
        } catch { return false }
    }
    private func remove(_ project: NativeStoryboard) {
        deletion = nil
        guard let scope, projects.contains(project) else { return }
        do {
            let next = projects.filter { $0.id != project.id }
            try NativeStoryboardStore.write(next, at: scope, expected: projects)
            projects = next; savedTitle = ""; notice = ""
            NativeStoryboardEditor.clearRecovery(project.id.uuidString)
            let directory = try NativeVideoAssemblyView.projectFolder(project.id)
            if FileManager.default.fileExists(atPath: directory.path) {
                do { try FileManager.default.removeItem(at: directory) }
                catch { notice = tr("Storyboard supprimé. Nettoyage des copies vidéo incomplet.", "Storyboard deleted. Video cleanup incomplete.") }
            }
        } catch { notice = tr("Suppression impossible. Recharge les données.", "Deletion failed. Reload data.") }
    }
}

private struct NativeStoryboardEditor: View {
    let language: NativeShellLocale
    let saveCopy: (NativeStoryboard) -> Bool
    let save: (NativeStoryboard) -> Bool
    @AppStorage(NativeAccounts.storageKey("vekaid.native.studio.shortDraft.v1")) private var script = ""
    @AppStorage(NativeAccounts.storageKey("vekaid.native.studio.suggestion.v1")) private var suggestion = ""
    @State private var draft: NativeStoryboard
    @State private var notice = ""
    @Environment(\.dismiss) private var dismiss

    @Environment(\.scenePhase) private var phase
    @State private var committed = false
    @State private var editing = false
    @State private var recoverySnapshot: Data?
    @State private var openedDraft = false
    private let baseline: NativeStoryboard
    private let recoveryKey: String
    @State private var owner = NativeAccountLoadToken()
    private static let key = "vekaid.native.studio.storyRecovery.v1"
    private struct Recovery: Codable {
        let baseline: NativeStoryboard?
        let draft: NativeStoryboard
    }

    static func clearRecovery(_ key: String) {
        let name = NativeAccounts.storageKey(Self.key)
        guard var entries = UserDefaults.standard.dictionary(forKey: name) else { return }
        entries.removeValue(forKey: key)
        if entries.isEmpty { UserDefaults.standard.removeObject(forKey: name) }
        else { UserDefaults.standard.set(entries, forKey: name) }
    }

    private func restore() {
        guard !openedDraft, owner.matchesCurrent() else { return }
        openedDraft = true
        editing = true
        let name = NativeAccounts.storageKey(Self.key)
        guard let data = UserDefaults.standard.dictionary(forKey: name)?[recoveryKey] as? Data else { return }
        guard let item = try? JSONDecoder().decode(Recovery.self, from: data),
              item.baseline == (recoveryKey == "new" ? nil : baseline) else {
            editing = false
            notice = tr("Brouillon incompatible. Copie automatique suspendue.", "Conflicting draft. Autosave paused.")
            return
        }
        recoverySnapshot = data
        draft = item.draft
        notice = tr("Brouillon récupéré. Enregistre pour valider.", "Draft restored. Save to confirm.")
    }

    private func unchangedRecovery() -> Bool {
        guard editing, owner.matchesCurrent() else { return false }
        let name = NativeAccounts.storageKey(Self.key)
        let raw = UserDefaults.standard.object(forKey: name)
        let entries = raw as? [String: Any]
        let current = entries?[recoveryKey]
        guard (raw == nil || entries != nil),
              (current == nil || current is Data), current as? Data == recoverySnapshot else {
            editing = false
            notice = tr("Une autre fenêtre a modifié ce brouillon. Partage ton plan avant de le rouvrir. La copie récente est conservée.",
                        "Another window edited this draft. Share your plan before reopening. The newer draft is preserved.")
            return false
        }
        return true
    }

    private func checkpoint() {
        guard !committed, unchangedRecovery() else { return }
        if draft == baseline {
            if recoverySnapshot != nil { Self.clearRecovery(recoveryKey); recoverySnapshot = nil }
            return
        }
        let record = Recovery(baseline: recoveryKey == "new" ? nil : baseline, draft: draft)
        let name = NativeAccounts.storageKey(Self.key)
        var entries = UserDefaults.standard.dictionary(forKey: name) ?? [:]
        guard let data = try? JSONEncoder().encode(record), data.count <= 400_000 else {
            notice = tr("Brouillon trop volumineux pour la récupération.", "Draft too large for recovery.")
            return
        }
        entries[recoveryKey] = data
        UserDefaults.standard.set(entries, forKey: name)
        recoverySnapshot = data
    }

    init(language: NativeShellLocale, initial: NativeStoryboard, creating: Bool, saveCopy: @escaping (NativeStoryboard) -> Bool, save: @escaping (NativeStoryboard) -> Bool) {
        baseline = initial
        recoveryKey = creating ? "new" : initial.id.uuidString
        self.saveCopy = saveCopy
        self.language = language; self.save = save; _draft = State(initialValue: initial)
    }
    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private func framingLabel(_ key: String) -> String {
        switch key {
        case "wide": return tr("Plan large", "Wide shot")
        case "close": return tr("Gros plan", "Close-up")
        case "detail": return tr("Détail", "Detail")
        case "screen": return tr("Capture d’écran", "Screen recording")
        default: return tr("Plan moyen", "Medium shot")
        }
    }
    private func splitScript(_ text: String) {
        guard owner.matchesCurrent(), draft == baseline, editing else { return }
        let lines = text.split(whereSeparator: { $0.isNewline })
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty, lines.count <= 40, lines.allSatisfy({ $0.utf16.count <= 1000 }) else {
            notice = tr("Prépare 1 à 40 lignes de 1 000 caractères maximum dans Shortform. Aucun texte n’a été coupé.", "Prepare 1–40 lines of up to 1,000 characters in Shortform. No text was truncated.")
            return
        }
        draft.shots = lines.map { NativeStoryboard.Shot(narration: $0) }
        notice = tr("Une ligne par plan. Donne un titre au projet puis vérifie la durée et les dialogues.", "One line per shot. Name the project, then review timings and dialogue.")
        checkpoint()
    }

    @State private var priorTiming: NativeStoryboard?
    @State private var appliedTiming: NativeStoryboard?

    private var timingTools: some View {
        DisclosureGroup(tr("Adapter la durée des plans", "Fit shots to a duration")) {
            Text(tr("Répartis la durée en secondes entières. Les premiers plans reçoivent le reste. Les clips déjà découpés gardent leurs coupes.", "Split whole seconds evenly. Earlier shots receive any remainder. Existing clip trims stay unchanged."))
                .font(.footnote)
            ForEach([15, 30, 60, 90, 120], id: \.self) { duration in
                Button(tr("Répartir \(duration) s", "Distribute \(duration) s")) {
                    let count = draft.shots.count
                    guard owner.matchesCurrent(), editing, count > 0, count <= duration else { return }
                    var next = draft
                    for i in next.shots.indices {
                        next.shots[i].seconds = duration / count + (i < duration % count ? 1 : 0)
                    }
                    guard next != draft else { return }
                    priorTiming = draft
                    appliedTiming = next
                    draft = next
                    checkpoint()
                }
                .buttonStyle(.borderless)
                .disabled(draft.shots.count > duration || !editing)
            }
            if let priorTiming, appliedTiming == draft {
                Button(tr("Annuler la répartition", "Undo timing change")) {
                    guard editing, owner.matchesCurrent(), appliedTiming == draft else { return }
                    draft = priorTiming
                    self.priorTiming = nil
                    appliedTiming = nil
                    checkpoint()
                }.buttonStyle(.borderless)
            }
        }
    }

    private var shootingPlan: String {
        var offset = 0
        var lines = [draft.title, tr("Durée : \(draft.totalSeconds) s", "Duration: \(draft.totalSeconds) s")]
        for (i, shot) in draft.shots.enumerated() {
            lines.append("\n\(i + 1) · \(offset)–\(offset + shot.seconds) s · " + framingLabel(shot.framing))
            lines.append(tr("Image : ", "Visual: ") + shot.visual)
            lines.append(tr("Narration : ", "Narration: ") + shot.narration)
            lines.append(tr("Son : ", "Sound: ") + shot.sound)
            offset += shot.seconds
        }
        return lines.joined(separator: "\n")
    }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                if recoveryKey == "new", draft == baseline, editing {
                    if !script.isEmpty {
                        Button(tr("Créer les plans depuis mon scénario Shortform", "Make shots from my Shortform script")) { splitScript(script) }
                    }
                    if !suggestion.isEmpty {
                        Button(tr("Créer les plans depuis la proposition IA", "Make shots from the AI suggestion")) { splitScript(suggestion) }
                    }
                    Button(tr("Bande-annonce tech · 6 plans de 5 s", "Tech trailer · six 5-second shots")) {
                        draft.title = tr("Bande-annonce technologique", "Technology trailer")
                        draft.shots = [tr("Le problème", "The problem"), tr("Le produit", "The product"),
                                       tr("Le geste clé", "Key interaction"), tr("La démonstration", "Demonstration"),
                                       tr("Le résultat", "Result"), tr("L’appel à l’action", "Call to action")].map {
                            NativeStoryboard.Shot(visual: $0)
                        }
                    }
                }
                TextField(tr("Titre du projet", "Project title"), text: $draft.title)
                if recoveryKey == "new" { timingTools }
                Text(tr("Durée totale : \(draft.totalSeconds) s", "Total duration: \(draft.totalSeconds) s")).font(.headline.monospacedDigit())
                if !notice.isEmpty { Text(notice).font(.footnote) }
            }
            ForEach(draft.shots) { shot in
                if let i = draft.shots.firstIndex(where: { $0.id == shot.id }) {
                    Section(tr("Plan \(i + 1)", "Shot \(i + 1)")) {
                        Picker(tr("Cadrage", "Framing"), selection: $draft.shots[i].framing) {
                            ForEach(["wide", "medium", "close", "detail", "screen"], id: \.self) { key in
                                Text(framingLabel(key)).tag(key)
                            }
                        }
                        Stepper(tr("Durée : \(draft.shots[i].seconds) s", "Duration: \(draft.shots[i].seconds) s"), value: $draft.shots[i].seconds, in: 1...120)
                        TextField(tr("Description visuelle", "Visual description"), text: $draft.shots[i].visual, axis: .vertical)
                        TextField(tr("Narration / dialogue", "Narration / dialogue"), text: $draft.shots[i].narration, axis: .vertical)
                        TextField(tr("Son / ambiance", "Sound / ambience"), text: $draft.shots[i].sound, axis: .vertical)
                        HStack {
                            Button { draft.shots.swapAt(i, i - 1) } label: { Image(systemName: "arrow.up") }
                                .disabled(i == 0).accessibilityLabel(tr("Monter", "Move up"))
                            Button { draft.shots.swapAt(i, i + 1) } label: { Image(systemName: "arrow.down") }
                                .disabled(i == draft.shots.count - 1).accessibilityLabel(tr("Descendre", "Move down"))
                            Spacer()
                            Button(role: .destructive) { draft.shots.removeAll { $0.id == shot.id } } label: { Image(systemName: "trash") }
                                .disabled(draft.shots.count <= 1).accessibilityLabel(tr("Retirer le plan", "Remove shot"))
                        }.buttonStyle(.borderless)
                    }
                }
            }
            Section {
                Button { draft.shots.append(.init()) } label: {
                    Label(tr("Ajouter un plan", "Add shot"), systemImage: "plus")
                }.disabled(draft.shots.count >= 40)
                if draft.valid {
                    if openedDraft && !editing && owner.matchesCurrent() {
                        Text(tr("La copie conserve le brouillon en conflit et crée un projet indépendant.", "A copy keeps the conflicting draft and creates an independent project."))
                            .font(.footnote)
                        Button {
                            guard !committed, owner.matchesCurrent() else { return }
                            var copy = draft
                            copy.id = UUID()
                            let prefix = tr("Copie · ", "Copy · ")
                            copy.title = prefix + draft.title
                            while copy.title.utf16.count > 120 { copy.title.removeLast() }
                            guard saveCopy(copy) else {
                                notice = tr("Copie impossible. Partage le plan avant de quitter puis vérifie la limite de 20 projets.", "Cannot save a copy. Share the plan before leaving and check the 20-project limit.")
                                return
                            }
                            committed = true
                            dismiss()
                        } label: {
                            Label(tr("Enregistrer une copie", "Save a copy"), systemImage: "doc.on.doc")
                        }
                    }
                    ShareLink(item: shootingPlan) { Label(tr("Partager le plan de tournage", "Share shooting plan"), systemImage: "square.and.arrow.up") }
                } else {
                    Text(tr("Renseigne un titre (120 caractères maximum) et limite les descriptions à 1 000 caractères, le son à 500.", "Enter a title (120 characters maximum), descriptions up to 1,000 characters and sound up to 500.")).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(tr("Storyboard", "Storyboard"))
        .onAppear { restore() }
        .task(id: draft) {
            do { try await Task.sleep(nanoseconds: 450_000_000) } catch { return }
            if !Task.isCancelled { checkpoint() }
        }
        .onChange(of: phase) { if $0 != .active { checkpoint() } }
        .onDisappear { checkpoint() }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(tr("Enregistrer", "Save")) {
                    guard unchangedRecovery() else { return }
                    if save(draft) {
                        committed = true
                        if editing { Self.clearRecovery(recoveryKey) }
                        dismiss()
                    }
                    else { notice = tr("Enregistrement impossible : données modifiées ou limite atteinte.", "Unable to save: data changed or limit reached.") }
                }.buttonStyle(.borderedProminent).disabled(!draft.valid || !editing)
            }
        }
    }
}
#endif
