import SwiftUI
import UniformTypeIdentifiers
#if canImport(CryptoKit)
import CryptoKit
#endif

struct NativeWorkspaceView: View {
    let language: NativeShellLocale
    let notesOnly: Bool
    @State private var noteOrigin = "all"
    private func origin(_ entry: NativeWorkspace.Entry) -> String {
        for kind in ["academy", "mission", "article", "release", "interview"] where entry.id.hasPrefix(kind + "-") { return kind }
        return "manual"
    }
    private var noteNavigator: some View {
        let french = language.identifier == "fr"
        let kinds = ["all", "academy", "mission", "article", "release", "interview", "manual"]
        let titles = french ? ["Toutes les notes", "Academy", "Missions", "Veille", "Livraisons", "Entretiens", "Autres notes"] :
            ["All notes", "Academy", "Missions", "Briefing", "Releases", "Interviews", "Other notes"]
        let entries = snapshot[.notes]
        return Section {
            Picker(french ? "Origine" : "Source", selection: $noteOrigin) {
                ForEach(kinds.indices, id: \.self) { i in
                    let count = i == 0 ? entries.count : entries.filter { origin($0) == kinds[i] }.count
                    Text(titles[i] + " · " + String(count)).tag(kinds[i])
                }
            }
            if entries.isEmpty {
                Text(french ? "Conserve une leçon ou un article depuis sa fiche. Retrouve ici sa source et ajoute ce que tu veux appliquer." : "Save a lesson or article from its detail screen. Revisit its source here and add what you want to apply.")
            }
            NavigationLink {
                edit(.notes, nil, template: RoleTemplate(id: "decision", group: .notes,
                    title: french ? "Décision à vérifier" : "Decision to revisit",
                    body: french ? "Question\n\nSource\n\nCe que je retiens\n\nDécision\n\nProchaine action\n\nDate de révision" : "Question\n\nSource\n\nKey takeaway\n\nDecision\n\nNext action\n\nReview date",
                    icon: "checklist"))
            } label: { Label(french ? "Préparer une décision" : "Prepare a decision", systemImage: "checklist") }
        }
    }
    let missions: [Mission]
    let saveMission: ((Mission, Mission) -> Bool)?
    let target: NativeWorkspace.Entry?
    let targetGroup: NativeWorkspace.Group?

    init(language: NativeShellLocale, missions: [Mission] = [], saveMission: ((Mission, Mission) -> Bool)? = nil,
         notesOnly: Bool = false, target: NativeWorkspace.Entry? = nil, targetGroup: NativeWorkspace.Group? = nil) {
        self.language = language
        self.missions = missions
        self.saveMission = saveMission
        self.notesOnly = notesOnly
        self.target = target
        self.targetGroup = targetGroup
    }
    private func tr(_ key: NativeWorkspaceCopy.Key) -> String {
        NativeWorkspaceCopy.text(key, language.identifier)
    }

    @AppStorage(NativeAccounts.storageKey(NativeLearnerProfile.storageKey)) private var storedRole = ""
    @State private var snapshot = NativeWorkspace.Snapshot()
    @State private var store: NativeWorkspaceStore?
    @State private var ready = false
    @State private var secureBackup = false
    @State private var restoredWorkspace: NativeWorkspace.Snapshot?
    @State private var importing = false
    @State private var exporting = false
    @State private var exportDocument: WorkspaceExport?
    @State private var pending: NativeWorkspace.Merge?
    @State private var message: String?
    @State private var query = ""
    @State private var selectedGroup: NativeWorkspace.Group?
    @State private var trashRecords: [NativeWorkspace.TrashRecord] = []
    @State private var trashUnavailable = false
    @State private var discardRecord: NativeWorkspace.TrashRecord?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion

    private var visibleGroups: [NativeWorkspace.Group] {
        notesOnly ? [.notes] : (selectedGroup.map { [$0] } ?? NativeWorkspace.Group.allCases)
    }

    var body: some View {
        Group {
            if let target, let targetGroup {
                if ready {
                    if let fresh = snapshot[targetGroup].first(where: { $0.id == target.id }) {
                        edit(targetGroup, fresh)
                    } else {
                        Text(tr(.noResults)).foregroundStyle(.secondary)
                    }
                } else if let message {
                    VStack {
                        Text(message)
                        Button(NativeReleaseQualityCopy.text(.retry, language.identifier)) { loadWorkspace() }
                    }
                } else {
                    ProgressView()
                }
            } else {
                workspaceList
            }
        }
        .task { loadWorkspace() }
    }

    private var workspaceList: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(notesOnly
                     ? (language.identifier == "fr" ? "Garde tes notes techniques, commandes expliquées et idées à retrouver plus tard. Touche Ajouter, donne un titre, écris la note puis enregistre." : "Keep technical notes, explained commands and ideas for later. Tap Add, enter a title, write and save.")
                     : (language.identifier == "fr" ? "Organise tes notes et éléments de travail. Choisis une catégorie, touche Ajouter, puis enregistre. Tu peux rechercher ou exporter tes données locales." : "Organize notes and work items. Choose a category, tap Add and save. You can search or export your local data."))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            if ready {
                if trashUnavailable {
                    Section {
                        Text(tr(.trashUnavailable)).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                let visibleTrash = trashRecords.filter { !notesOnly || $0.group == .notes }
                if !visibleTrash.isEmpty {
                    Section {
                        DisclosureGroup(tr(.trash) + " (\(visibleTrash.count))") {
                            ForEach(visibleTrash) { record in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(verbatim: record.entry.title).font(.headline)
                                    Text(record.removedAt.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption).foregroundStyle(.secondary)
                                    Button { restore(record) } label: {
                                        Label(tr(.restore), systemImage: "arrow.uturn.backward")
                                    }.accessibilityIdentifier(record.id == visibleTrash.first?.id ? "native-workspace-undo-delete" : "native-workspace-undo-delete-" + record.id.uuidString)
                                    Button(tr(.discard), role: .destructive) { discardRecord = record }
                                }
                            }
                        }
                    }
                }
            }
            if ready && !notesOnly {
                roleTools
            }
            if ready {
                Section {
                    NavigationLink {
                        NativeWorkspaceActivityView(language: language)
                    } label: {
                        Label(language.identifier == "fr" ? "Cette semaine et révisions" : "This week and reviews", systemImage: "calendar")
                    }
                    .accessibilityIdentifier("native-workspace-activity")
                }
            }
            if !notesOnly {
                VEKAIDSection(tr(.local)) {
                    Text(tr(.migration))
                        .foregroundStyle(.secondary)
                    Button(language.identifier == "fr" ? "Sauvegarde chiffrée de l’espace de travail" : "Encrypted workspace backup") {
                        restoredWorkspace = nil
                        secureBackup = true
                    }
                    .disabled(!ready || pending != nil || exporting || importing)
                    Button { importing = true } label: {
                        NativeProductRoute(title: tr(.importBackup), icon: "square.and.arrow.down")
                    }
                    .buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("native-workspace-import")
                    .disabled(!ready)
                    Button {
                        do {
                            guard let store else { return }
                            exportDocument = WorkspaceExport(payload: try NativeWorkspace.encode(store.load()))
                            exporting = true
                        } catch { message = tr(.exportError) }
                    } label: {
                        Label(tr(.exportBackup), systemImage: "square.and.arrow.up")
                    }
                    .disabled(!ready)
                    if ready, let message { Text(message).font(.footnote).accessibilityAddTraits(.updatesFrequently) }
                }
            }
            if !ready {
                Section {
                    if let message {
                        Text(message).foregroundStyle(.secondary).accessibilityAddTraits(.updatesFrequently)
                        Button(NativeReleaseQualityCopy.text(.retry, language.identifier)) { loadWorkspace() }
                            .accessibilityIdentifier("native-workspace-retry")
                    } else {
                        ProgressView(NativeCommerceCopy.text(.loading, language.identifier))
                            .accessibilityIdentifier("native-workspace-loading")
                    }
                }
            }
            if notesOnly {
                if ready { noteNavigator }
                Section {
                    Label(tr(.local), systemImage: "internaldrive")
                        .foregroundStyle(.secondary)
                    if ready, let message { Text(message).font(.footnote).accessibilityAddTraits(.updatesFrequently) }
                }
            }
            if ready {
                if !notesOnly {
                    Section {
                        NativeAnchoredFilterBar(items: [nil as NativeWorkspace.Group?] + NativeWorkspace.Group.allCases.map { Optional($0) },
                                                selection: $selectedGroup) { group in
                            group.map { groupTitle($0) } ?? NativeUXText.all(language.identifier)
                        }
                        .accessibilityIdentifier("native-workspace-group-filter")
                    }
                }
                if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                   visibleGroups.allSatisfy({ filtered(snapshot[$0]).isEmpty }) {
                    Section {
                        Button(NativeReleaseQualityCopy.text(.clearFilters, language.identifier)) { query = ""; noteOrigin = "all" }
                            .accessibilityIdentifier("native-workspace-clear-search")
                    }
                }
                ForEach(visibleGroups) { group in
                    Section {
                        NavigationLink {
                            edit(group, nil)
                        } label: {
                            Label(tr(.add), systemImage: "plus")
                        }
                        let entries = filtered(snapshot[group])
                        if entries.isEmpty {
                            Text(tr(query.isEmpty ? .empty : .noResults))
                                .foregroundStyle(.secondary)
                        }
                        ForEach(entries) { entry in
                            NavigationLink {
                                edit(group, entry)
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: group == .notes ? "note.text" : (group == .studio ? "folder" : "checkmark.shield"))
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                        .frame(width: 28, height: 28)
                                        .accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(verbatim: entry.title)
                                            .font(.headline)
                                            .fixedSize(horizontal: false, vertical: true)
                                        if !entry.body.isEmpty {
                                            Text(verbatim: String(entry.body.prefix(160)))
                                                .font(.subheadline)
                                                .foregroundStyle(VEKAIDTheme.muted)
                                                .lineLimit(2)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.vertical, 5)
                                .accessibilityElement(children: .combine)
                            }
                            .contextMenu {
                                ShareLink(item: entry.title + "\n" + entry.body)
                            }
                        }
                    } header: {
                        HStack {
                            VEKAIDSectionLabel(groupTitle(group))
                            Spacer(minLength: 4)
                            NativeUXCount(value: filtered(snapshot[group]).count,
                                          total: snapshot[group].count, locale: language.locale)
                                .font(.caption.monospacedDigit()).foregroundStyle(VEKAIDTheme.muted)
                        }
                    }
                }
            }

        }
        .navigationTitle(notesOnly ? "Second Brain" : "Workspace")
        .searchable(text: $query, prompt: Text(tr(.search)))
        .onAppear {
            if let store {
                do {
                    snapshot = try store.load()
                    refreshTrash(store)
                } catch { message = tr(.storageError) }
            }
        }
        .sheet(isPresented: $secureBackup, onDismiss: {
            guard let restored = restoredWorkspace else { return }
            restoredWorkspace = nil
            guard ready, let store else { return }
            do { try reviewImport(restored, store: store) }
            catch { message = tr(.invalidImport) }
        }) {
            if let store {
                NativeSecureBackupView<NativeWorkspace.Snapshot>(
                    french: language.identifier == "fr", scope: .workspace, canExport: true,
                    encode: { try NativeWorkspace.encode(store.load()) },
                    decode: { try NativeWorkspace.decode($0) }
                ) { incoming in
                    restoredWorkspace = incoming
                    secureBackup = false
                }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                guard ready, let store else { return }
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let source = try NativeWorkspace.boundedRead(url)
                let imported = try NativeWorkspace.decode(source)
                try reviewImport(imported, store: store)
            } catch {
                if (error as? CocoaError)?.code != .userCancelled {
                    message = tr(.invalidImport)
                }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .json, defaultFilename: "vekaid-workspace") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: message = tr(.exportDone)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled {
                    message = tr(.exportFailed)
                }
            }
        }
        .confirmationDialog(tr(.discard), isPresented: Binding(
            get: { discardRecord != nil }, set: { if !$0 { discardRecord = nil } }
        ), titleVisibility: .visible, presenting: discardRecord) { record in
            Button(tr(.discard), role: .destructive) {
                guard let store else { return }
                do { try store.discardTrash(record); refreshTrash(store) }
                catch { message = tr(.saveError) }
                discardRecord = nil
            }
            Button(tr(.cancel), role: .cancel) { discardRecord = nil }
        } message: { record in
            Text(verbatim: record.entry.title)
        }
        .confirmationDialog(tr(.importTitle), isPresented: Binding(
            get: { pending != nil },
            set: { if !$0 { pending = nil } }
        ), titleVisibility: .visible, presenting: pending) { preview in
            Button(tr(.importAction)) { save(preview) }
            Button(tr(.cancel), role: .cancel) { pending = nil }
        } message: { preview in
            Text(NativeWorkspaceCopy.counts(.counts, language.identifier, [preview.added, preview.unchanged, preview.conflicts]))
        }
    }

    private struct RoleTemplate: Identifiable {
        let id: String
        let group: NativeWorkspace.Group
        let title: String
        let body: String
        let icon: String
    }

    private var roleTemplates: [RoleTemplate] {
        let fr = language.identifier == "fr"
        func make(_ id: String, _ group: NativeWorkspace.Group, _ titleFR: String, _ titleEN: String,
                  _ fieldsFR: [String], _ fieldsEN: [String], _ icon: String) -> RoleTemplate {
            RoleTemplate(id: id, group: group, title: fr ? titleFR : titleEN,
                         body: (fr ? fieldsFR : fieldsEN).map { $0 + ":\n" }.joined(separator: "\n"), icon: icon)
        }
        switch NativeLearnerProfile.stored(storedRole) {
        case .beginner:
            return [
                make("first-note", .notes, "Ma fiche découverte", "My discovery note",
                     ["Ce que j’ai découvert", "Ce que cela signifie avec mes mots", "Un exemple", "Ma prochaine question"],
                     ["What I discovered", "What it means in my own words", "An example", "My next question"], "leaf"),
                make("first-guide", .studio, "Mon guide pas à pas", "My step-by-step guide",
                     ["Objectif", "Étapes", "Résultat observé", "Ce que je dois revoir"],
                     ["Goal", "Steps", "Observed result", "What I should review"], "list.number")
            ]
        case .student:
            return [
                make("study", .notes, "Fiche de révision", "Study sheet",
                     ["Concept", "Définition", "Exemple", "Questions à revoir"],
                     ["Concept", "Definition", "Example", "Questions to review"], "book"),
                make("coursework", .studio, "Dossier de projet étudiant", "Coursework project",
                     ["Sujet", "Livrables", "Échéance", "Sources et résultat"],
                     ["Topic", "Deliverables", "Deadline", "Sources and result"], "graduationcap")
            ]
        case .technician:
            return [
                make("incident", .studio, "Ticket de support", "Support ticket",
                     ["Symptôme et impact", "Environnement autorisé", "Hypothèses", "Vérifications effectuées", "Résolution et confirmation"],
                     ["Symptom and impact", "Authorized environment", "Hypotheses", "Checks performed", "Resolution and confirmation"], "wrench.and.screwdriver"),
                make("runbook", .notes, "Procédure de dépannage", "Troubleshooting runbook",
                     ["Périmètre", "Prérequis", "Étapes sûres", "Vérification", "Escalade"],
                     ["Scope", "Prerequisites", "Safe steps", "Verification", "Escalation"], "list.clipboard")
            ]
        case .developer:
            return [
                make("design", .studio, "Décision d’architecture", "Architecture decision",
                     ["Contexte", "Options", "Décision", "Compromis", "Critères de validation"],
                     ["Context", "Options", "Decision", "Trade-offs", "Acceptance criteria"], "chevron.left.forwardslash.chevron.right"),
                make("review", .audit, "Revue de code locale", "Local code review",
                     ["Projet et référence", "Comportement attendu", "Risques", "Observations", "Actions restantes"],
                     ["Project and reference", "Expected behavior", "Risks", "Observations", "Remaining actions"], "checklist")
            ]
        case .itPro:
            return [
                make("change", .studio, "Plan de changement", "Change plan",
                     ["Service et impact", "Prérequis", "Étapes", "Retour arrière", "Contrôles de reprise"],
                     ["Service and impact", "Prerequisites", "Steps", "Rollback", "Recovery checks"], "server.rack"),
                make("restore", .audit, "Compte rendu de restauration", "Restore report",
                     ["Environnement de test", "Sauvegarde", "Temps de reprise mesuré", "Écarts", "Actions"],
                     ["Test environment", "Backup", "Measured recovery time", "Gaps", "Actions"], "arrow.counterclockwise")
            ]
        case .cyberSwitch:
            return [
                make("risk", .audit, "Analyse de risque", "Risk assessment",
                     ["Actif et périmètre autorisé", "Menace", "Impact", "Contrôles existants", "Mesures proposées"],
                     ["Asset and authorized scope", "Threat", "Impact", "Existing controls", "Proposed controls"], "shield.lefthalf.filled"),
                make("lab", .studio, "Journal de laboratoire", "Lab journal",
                     ["Objectif", "Environnement isolé", "Observations", "Preuve", "Limites"],
                     ["Goal", "Isolated environment", "Observations", "Evidence", "Limits"], "flask")
            ]
        case nil: return []
        }
    }

    @ViewBuilder private var roleTools: some View {
        if let role = NativeLearnerProfile.stored(storedRole) {
            Section {
                ForEach(roleTemplates) { template in
                    NavigationLink {
                        edit(template.group, nil, template: template)
                    } label: {
                        Label(template.title, systemImage: template.icon)
                    }
                    .accessibilityIdentifier("native-workspace-template-\(template.id)")
                }
            } header: {
                VEKAIDSectionLabel(role.name(language.identifier))
            }
        }
    }

    private func loadWorkspace() {
        guard !ready, store == nil else { return }
        message = nil
        do {
            let storage = try NativeWorkspaceStore.defaultStore()
            snapshot = try storage.load()
            store = storage
            ready = true
            refreshTrash(storage)
        } catch {
            message = tr(.storageError)
        }
    }

    private func edit(_ group: NativeWorkspace.Group, _ entry: NativeWorkspace.Entry?, template: RoleTemplate? = nil) -> some View {
        WorkspaceEntryEditor(section: groupTitle(group), group: group, language: language, entry: entry, missions: missions, saveMission: saveMission,
                             initialTitle: template?.title ?? "", initialBody: template?.body ?? "", remove: { expected in try remove(group, expected) }) { title, body in
            guard let store else { return false }
            do {
                let fresh = try store.load()
                snapshot = fresh
                let proposal = try NativeWorkspace.edited(fresh, group: group, replacing: entry,
                                                          title: title, body: body)
                try store.save(proposal)
                snapshot = proposal
                // An outstanding import preview can no longer be replayed over this edit.
                pending = nil
                return true
            } catch { return false }
        }
    }

    private func remove(_ group: NativeWorkspace.Group, _ expected: NativeWorkspace.Entry) throws {
        guard let store else { throw CocoaError(.fileWriteUnknown) }
        snapshot = try store.moveToTrash(group: group, expected: expected)
        refreshTrash(store)
        pending = nil
    }

    private func refreshTrash(_ store: NativeWorkspaceStore) {
        do {
            trashRecords = try store.trash(in: snapshot)
            trashUnavailable = false
        } catch {
            trashRecords = []
            trashUnavailable = true
        }
    }

    private func restore(_ removed: NativeWorkspace.TrashRecord) {
        guard let store else { return }
        do {
            snapshot = try store.restoreTrash(removed)
            pending = nil
            refreshTrash(store)
            message = nil
        } catch { message = tr(.deleteChanged) }
    }

    private func filtered(_ entries: [NativeWorkspace.Entry]) -> [NativeWorkspace.Entry] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let scoped = notesOnly && noteOrigin != "all" ? entries.filter { origin($0) == noteOrigin } : entries
        guard !term.isEmpty else { return scoped }
        return scoped.filter {
            $0.title.localizedStandardContains(term) || $0.body.localizedStandardContains(term)
        }
    }
    private func groupTitle(_ group: NativeWorkspace.Group) -> String {
        switch group {
        case .notes: return "Second Brain"
        case .studio: return "Studio"
        case .audit: return NativeWorkspaceCopy.auditTitle(language.identifier)
        }
    }
    private func reviewImport(_ incoming: NativeWorkspace.Snapshot, store: NativeWorkspaceStore) throws {
        guard try NativeWorkspaceStore.defaultStore().path == store.path else {
            pending = nil
            message = tr(.stale)
            return
        }
        snapshot = try store.load()
        let plan = try NativeWorkspace.merge(local: snapshot, incoming: incoming)
        pending = plan.added == 0 ? nil : plan
        message = plan.added == 0 ? tr(.noChanges) : nil
    }

    private func save(_ preview: NativeWorkspace.Merge) {
        do {
            guard let store else { return }
            let activeStore = try NativeWorkspaceStore.defaultStore()
            guard activeStore.path == store.path else {
                message = tr(.stale)
                pending = nil
                return
            }
            let latest = try activeStore.load()
            guard latest == snapshot else {
                snapshot = latest
                message = tr(.stale)
                pending = nil
                return
            }
            try activeStore.save(preview.snapshot)
            snapshot = preview.snapshot
            refreshTrash(activeStore)
            message = NativeWorkspaceCopy.counts(.imported, language.identifier, [preview.added])
        } catch {
            message = tr(.saveError)
        }
        pending = nil
    }
}


private struct WorkspaceEntryEditor: View {
    @Environment(\.threadMissionAccess) private var missionAccess
    @State private var noteSpace = NativeAccountLoadToken()
    @Environment(\.dismiss) private var dismiss
    let section: String
    let group: NativeWorkspace.Group
    let language: NativeShellLocale
    private func tr(_ key: NativeWorkspaceCopy.Key) -> String {
        NativeWorkspaceCopy.text(key, language.identifier)
    }
    let entry: NativeWorkspace.Entry?
    let missions: [Mission]
    let saveMission: ((Mission, Mission) -> Bool)?
    let remove: (NativeWorkspace.Entry) throws -> Void
    let save: (String, String) -> Bool
    @State private var confirmRemoval = false
    @State private var removalError: NativeWorkspaceCopy.Key?
    @State private var title: String
    @State private var content: String
    @State private var failed = false

    init(section: String, group: NativeWorkspace.Group, language: NativeShellLocale, entry: NativeWorkspace.Entry?, missions: [Mission], saveMission: ((Mission, Mission) -> Bool)?,
         initialTitle: String = "", initialBody: String = "", remove: @escaping (NativeWorkspace.Entry) throws -> Void, save: @escaping (String, String) -> Bool) {
        self.section = section
        self.group = group
        self.language = language
        self.entry = entry
        self.missions = missions
        self.saveMission = saveMission
        self.remove = remove
        self.save = save
        _title = State(initialValue: entry?.title ?? initialTitle)
        _content = State(initialValue: entry?.body ?? initialBody)
    }

    #if canImport(CryptoKit)
    // A stable, domain-specific UUID keeps one mission per note without recording
    // the note contents or a second mapping in UserDefaults.
    private func missionID(for entry: NativeWorkspace.Entry) -> UUID {
        var bytes = Array(SHA256.hash(data: Data(("vekaid.note.mission.v1/" + entry.id).utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0f) | 0x80
        bytes[8] = (bytes[8] & 0x3f) | 0x80
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }

    @ViewBuilder private func noteMission(_ entry: NativeWorkspace.Entry) -> some View {
        if group == .notes, !entry.id.hasPrefix("mission-"), let access = missionAccess {
            let id = missionID(for: entry)
            let fr = language.identifier == "fr"
            if let existing = access.missions.first(where: { $0.id == id }) {
                NavigationLink {
                    NativeMissionEditor(mission: existing, language: language) { updated in
                        noteSpace.matchesCurrent() && access.update(existing, updated)
                    }
                } label: {
                    Label(existing.title, systemImage: existing.completed ? "checkmark.circle" : "checklist")
                }
            } else {
                let fits = entry.body.utf16.count <= NativeMissionChanges.maxNote
                NavigationLink {
                    NativeMissionEditor(mission: Mission(id: id, title: entry.title, context: fits ? entry.body : nil),
                                        language: language, creating: true) { draft in
                        guard noteSpace.matchesCurrent(), draft.id == id,
                              let current = try? NativeWorkspaceStore.defaultStore().load(),
                              current[.notes].contains(entry) else { return false }
                        return access.create(draft)
                    }
                } label: {
                    Label(fr ? "Créer une mission à partir de la note" : "Create a mission from this note", systemImage: "checklist")
                }
                .disabled(title != entry.title || content != entry.body)
                Text(fits
                     ? (fr ? "Vérifie le contexte copié avant d’enregistrer. Les modifications futures de la note resteront séparées." : "Review the copied context before saving. Later note edits stay separate.")
                     : (fr ? "Note trop longue pour le contexte. Seul le titre sera repris. Ajoute un résumé dans la mission." : "The note exceeds the context limit. Only its title will be copied. Add a summary in the mission."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
    #endif

    @ViewBuilder private func sourceLink(_ entry: NativeWorkspace.Entry) -> some View {
        let label = NativeExpansionCopy.text(.sources, language.identifier)
        if entry.id.hasPrefix("academy-"), let lesson = Int(entry.id.dropFirst("academy-".count)),
           (0..<10_000).contains(lesson) {
            NavigationLink { AcademyView(targetLessonID: lesson) } label: {
                Label(label, systemImage: "book")
            }
        } else if entry.id.hasPrefix("mission-"),
                  let id = UUID(uuidString: String(entry.id.dropFirst("mission-".count))),
                  let mission = missions.first(where: { $0.id == id }), let saveMission {
            // A captured note is a snapshot; open the live mission with its normal stale-write check.
            NavigationLink {
                NativeMissionEditor(mission: mission, language: language) { updated in saveMission(mission, updated) }
            } label: { Label(label, systemImage: "checklist") }
        }
        #if canImport(CryptoKit)
        if entry.id.hasPrefix("article-"),
                let url = entry.body.split(separator: "\n", omittingEmptySubsequences: false).dropFirst(2).first.flatMap({ URL(string: String($0)) }),
                NativeBriefingArticle.isPublicReference(url),
                entry.id == "article-" + SHA256.hash(data: Data(url.absoluteString.utf8)).map({ String(format: "%02x", $0) }).joined() {
            NavigationLink { NativeCapturedArticleView(url: url, language: language) } label: {
                Label(label, systemImage: "newspaper")
            }
        }
        #endif
    }

    private var valid: Bool {
        (1...200).contains(title.trimmingCharacters(in: .whitespacesAndNewlines).utf16.count)
            && content.utf16.count <= 20_000
    }

    var body: some View {
        VEKAIDSignatureForm {
            VEKAIDSection(section) {
                NativeLabeledField(label: tr(.title), text: $title)
                if let entry { Text(verbatim: entry.date).font(.footnote).foregroundStyle(.secondary) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr(.body)).font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
                    TextEditor(text: $content).frame(minHeight: 180).accessibilityLabel(tr(.body))
                }
            }
            if let entry {
                sourceLink(entry)
                #if canImport(CryptoKit)
                noteMission(entry)
                #endif
                if group == .audit {
                    NavigationLink { NativeLessonEvidenceView(audit: entry, language: language) } label: {
                        Label(language.identifier == "fr" ? "Preuves liées à la fiche" : "Linked evidence", systemImage: "doc.text")
                    }
                    .disabled(title != entry.title || content != entry.body)
                }
                NavigationLink {
                    NativeWorkspaceLinksView(language: language, group: group, entry: entry, missions: missions, saveMission: saveMission)
                } label: {
                    Label(language.identifier == "fr" ? "Notes et décisions liées" : "Linked notes and decisions", systemImage: "link")
                }
                .disabled(title != entry.title || content != entry.body)
            }
            if let removalError {
                Text(tr(removalError))
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if failed {
                Text(tr(.entryError))
                    .foregroundStyle(.secondary)
            }
            if entry != nil {
                Button(tr(.deleteEntry), role: .destructive) { confirmRemoval = true }
                    .accessibilityIdentifier("native-workspace-delete")
            }
        }
        .alert(tr(.moveToTrash), isPresented: $confirmRemoval) {
            Button(tr(.cancel), role: .cancel) {}
            Button(tr(.deleteEntry), role: .destructive) {
                guard let entry else { return }
                do {
                    try remove(entry)
                    dismiss()
                } catch NativeWorkspace.TrashFailure.full {
                    removalError = .trashFull
                } catch NativeWorkspace.Rejection.changed {
                    removalError = .deleteChanged
                } catch {
                    removalError = .saveError
                }
            }
        } message: {
            if let entry { Text(verbatim: entry.title) }
        }
        .navigationTitle(tr(entry == nil ? .newEntry : .editEntry))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(tr(.save)) {
                    if save(title, content) { dismiss() } else { failed = true }
                }.disabled(!valid || (entry?.title == title && entry?.body == content))
            }
        }
    }
}

private struct WorkspaceExport: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let payload: Data

    init(payload: Data) { self.payload = payload }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        _ = try NativeWorkspace.decode(data)
        payload = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: payload)
    }
}


#if canImport(CryptoKit)
private struct NativeCapturedArticleView: View {
    let url: URL
    let language: NativeShellLocale
    @State private var reader = NativeBriefingRepository()
    @State private var article: NativeBriefingArticle?
    @State private var loaded = false

    var body: some View {
        Group {
            if let article {
                NativeBriefingDetail(article: article, content: article.localized(language.identifier),
                                     linkLabel: NativeExpansionCopy.text(.sources, language.identifier),
                                     controlLanguage: language.identifier)
            } else if loaded {
                VEKAIDSignatureList(editorial: true) {
                    Section {
                        Text(NativeWorkspaceCopy.text(.noResults, language.identifier))
                        Link(NativeExpansionCopy.text(.sources, language.identifier), destination: url)
                        Text(verbatim: url.absoluteString).font(.footnote).textSelection(.enabled)
                    }
                }
            } else { ProgressView() }
        }
        .task {
            let edition = await reader.offline()
            guard !Task.isCancelled else { return }
            article = edition?.edition.items.first(where: { $0.url == url })
            loaded = true
        }
    }
}
#endif
