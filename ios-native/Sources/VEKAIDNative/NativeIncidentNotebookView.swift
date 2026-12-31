import SwiftUI

/// In-progress incident kept in the view state so step changes and pushed screens
/// (history, Workspace, linked evidence) never drop the user's answers.
struct NativeIncidentDraft: Equatable {
    enum Scenario: String, CaseIterable, Identifiable {
        case slow, network, storage, account
        var id: String { rawValue }
        func title(_ fr: Bool) -> String {
            switch self {
            case .slow: return fr ? "Ordinateur lent" : "Slow computer"
            case .network: return fr ? "Réseau indisponible" : "Network unavailable"
            case .storage: return fr ? "Stockage plein" : "Storage full"
            case .account: return fr ? "Compte verrouillé" : "Locked account"
            }
        }
        func questions(_ fr: Bool) -> [String] {
            switch self {
            case .slow:
                return fr ? ["Depuis quand et dans quelles applications ? Le problème touche-t-il une seule tâche ?", "Consulte le gestionnaire de tâches ou le moniteur d’activité : observe CPU, RAM et disque, sans arrêter de processus.", "Vérifie l’espace libre et les mises à jour en attente. Consigne les observations sans supprimer de fichiers.", "Après un redémarrage autorisé et coordonné si nécessaire, le problème persiste-t-il ? Sinon, documente la différence."] :
                    ["When did it start and which apps are affected? Is it limited to one task?", "View Task Manager or Activity Monitor: observe CPU, RAM and disk without stopping processes.", "Check free space and pending updates. Record observations without deleting files.", "After an authorized, coordinated restart if appropriate, does the issue persist? Document the difference."]
            case .network:
                return fr ? ["Quels appareils et services sont touchés ? Vérifie si le problème est local ou partagé.", "Vérifie visuellement la connexion Wi-Fi ou Ethernet et le mode avion, sans modifier la configuration.", "Vérifie si des services ordinaires autorisés répondent. Note les messages de panne, sans partager les adresses privées.", "Consulte l’état publié du service ou demande au support autorisé. Documente la résolution ou l’escalade."] :
                    ["Which devices and services are affected? Check whether the issue is local or shared.", "Visually check Wi-Fi or Ethernet and airplane mode without changing configuration.", "Check whether normal authorized services respond. Note errors without sharing private addresses.", "Check the service status or contact authorized support. Document resolution or escalation."]
            case .storage:
                return fr ? ["Quel appareil ou volume est concerné et combien d’espace libre reste-t-il ?", "Consulte les catégories de stockage via les réglages système, sans ouvrir de données qui ne t’appartiennent pas.", "Identifie les éléments pouvant être archivés selon les règles de ton organisation. Ne supprime rien sans autorisation et sauvegarde.", "Vérifie l’espace disponible après une action autorisée ; consigne les résultats ou escalade."] :
                    ["Which device or volume is affected and how much free space remains?", "Review storage categories in system settings without opening data that is not yours.", "Identify items eligible for archiving under organizational rules. Do not delete anything without approval and backup.", "Check free space after an authorized action; record the result or escalate."]
            case .account:
                return fr ? ["Quel service est concerné ? Ne consigne aucun mot de passe, code MFA ni jeton.", "Lis le message d’erreur exact en retirant les identifiants personnels ; vérifie si une panne du service est signalée.", "Utilise uniquement la procédure de récupération officielle ou contacte l’administrateur autorisé. N’essaie pas de deviner le mot de passe.", "Confirme le rétablissement avec la personne autorisée, ou consigne une escalade sans secret."] :
                    ["Which service is affected? Do not record passwords, MFA codes or tokens.", "Read the error message with personal identifiers removed; check for a reported service outage.", "Use only the official recovery process or contact an authorized administrator. Do not guess passwords.", "Confirm recovery with the authorized person or record an escalation without secrets."]
            }
        }
    }

    enum Scope: String, CaseIterable {
        case unknown, individual, shared
        func title(_ fr: Bool) -> String {
            switch self {
            case .unknown: return fr ? "Périmètre inconnu" : "Unknown scope"
            case .individual: return fr ? "Cas isolé" : "Individual issue"
            case .shared: return fr ? "Incident collectif" : "Shared incident"
            }
        }
    }

    var scenario: Scenario = .slow
    var scope: Scope = .unknown
    var step = 0
    var observations: [String] = Array(repeating: "", count: 4)
    var context = ""
    var outcome = ""

    /// Any real content or explicit choice makes leaving a destructive action.
    var hasStarted: Bool {
        guard step == 0, scenario == .slow, scope == .unknown else { return true }
        if !context.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            !outcome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
        return observations.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// Once an observation exists the prompts must not change under saved answers.
    var choicesLocked: Bool {
        step > 0 || observations.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    mutating func reset() { self = NativeIncidentDraft() }

    func prompts(_ fr: Bool) -> [String] {
        var list = scenario.questions(fr)
        switch scope {
        case .unknown:
            return list
        case .shared:
            list[1] = fr ? "Délimite les services touchés et l’heure de début. Consulte les alertes internes sans collecter d’identifiants." : "Record affected services and onset time. Check internal alerts without collecting identifiers."
            list[2] = fr ? "Cherche un incident collectif ouvert. Transmets l’impact au responsable du service avant toute intervention individuelle." : "Check for an existing outage. Report impact to the service owner before individual action."
            list[3] = fr ? "Le responsable confirme-t-il la reprise ? Note la vérification des utilisateurs ou la prochaine échéance de suivi." : "Has the owner confirmed recovery? Record user verification or the next follow-up time."
        case .individual:
            list[1] = (fr ? "Compare avec un poste fonctionnel autorisé. " : "Compare with an authorized working device. ") + list[1]
        }
        return list
    }
}

enum NativeIncidentLookup {
    /// Identify the saved audit entry by its own identifier, never by list position.
    static func auditEntry(id: String?, in snapshot: NativeWorkspace.Snapshot) -> NativeWorkspace.Entry? {
        guard let id, !id.isEmpty else { return nil }
        return snapshot[.audit].first { $0.id == id }
    }
}

struct NativeIncidentNotebookView: View {
    let language: NativeShellLocale
    @Environment(\.dismiss) private var dismiss
    @State private var draft = NativeIncidentDraft()
    @State private var notice: String?
    @State private var savedID: String?
    @State private var savedEntry: NativeWorkspace.Entry?
    @State private var confirmAbandon = false
    private var saved: Bool { savedID != nil }
    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ a: String, _ b: String) -> String { fr ? a : b }
    private var prompts: [String] { draft.prompts(fr) }
    private var scopeTitle: String { draft.scope.title(fr) }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Diagnostic guidé et manuel. Aucune commande ni modification n’est exécutée sur l’appareil distant.", "Manual guided diagnosis. No command or change is executed on a remote device."))
                    .font(.footnote).foregroundStyle(.secondary)
                NavigationLink {
                    NativeIncidentHistory(language: language)
                } label: {
                    Label(tr("Historique des incidents et audits", "Incident and audit history"), systemImage: "clock.arrow.circlepath")
                }
                Picker(tr("Incident", "Incident"), selection: $draft.scenario) {
                    ForEach(NativeIncidentDraft.Scenario.allCases) { item in Text(item.title(fr)).tag(item) }
                }.disabled(saved || draft.choicesLocked)
                Picker(tr("Périmètre", "Scope"), selection: $draft.scope) {
                    Text(tr("À déterminer", "Unknown")).tag(NativeIncidentDraft.Scope.unknown)
                    Text(tr("Cas isolé", "Individual")).tag(NativeIncidentDraft.Scope.individual)
                    Text(tr("Plusieurs utilisateurs", "Multiple users")).tag(NativeIncidentDraft.Scope.shared)
                }.disabled(saved || draft.choicesLocked)
                TextField(tr("Contexte non confidentiel", "Non-confidential context"), text: $draft.context, axis: .vertical).disabled(saved)
            }
            if draft.step < 4 {
                Section {
                    ProgressView(value: Double(draft.step + 1), total: 4)
                    Text(prompts[draft.step]).font(.headline)
                    TextField(tr("Observations", "Observations"), text: $draft.observations[draft.step], axis: .vertical)
                        .lineLimit(3...6)
                    Button(tr("Étape suivante", "Next step")) { draft.step += 1 }
                        .disabled(draft.observations[draft.step].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draft.observations[draft.step].utf16.count > 1800)
                    if draft.step > 0 { Button(tr("Précédent", "Previous")) { draft.step -= 1 } }
                }
            } else {
                Section {
                    TextField(tr("Résultat, cause probable ou escalade", "Outcome, probable cause or escalation"), text: $draft.outcome, axis: .vertical).disabled(saved)
                    Button(tr("Enregistrer dans Workspace", "Save in Workspace")) { save() }
                        .disabled(saved || draft.outcome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draft.outcome.utf16.count > 1800 || draft.context.utf16.count > 1800)
                    if !saved { Button(tr("Revoir les observations", "Review observations")) { draft.step = 3 } }
                    if let notice { Text(notice).font(.footnote) }
                    if saved {
                        Button(tr("Nouvel incident", "New incident")) {
                            draft.reset()
                            notice = nil
                            savedID = nil
                            savedEntry = nil
                        }
                        if let savedEntry {
                            NavigationLink {
                                NativeWorkspaceView(language: language, target: savedEntry, targetGroup: .audit)
                            } label: { Label("Workspace", systemImage: "tray.full") }
                            NavigationLink { NativeLessonEvidenceView(audit: savedEntry, language: language) } label: {
                                Label(tr("Documenter une preuve", "Document evidence"), systemImage: "doc.text")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(tr("Carnet d’incidents", "Incident notebook"))
        .navigationBarBackButtonHidden(draft.hasStarted && !saved)
        .interactiveDismissDisabled(draft.hasStarted && !saved)
        .toolbar {
            if draft.hasStarted && !saved {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { confirmAbandon = true } label: {
                        Label(tr("Retour", "Back"), systemImage: "chevron.left")
                    }
                    .accessibilityLabel(tr("Retour", "Back"))
                }
            }
        }
        .confirmationDialog(tr("Abandonner cet incident commencé ?", "Abandon this started incident?"),
                            isPresented: $confirmAbandon, titleVisibility: .visible) {
            Button(tr("Abandonner l’incident", "Discard incident"), role: .destructive) {
                draft.reset()
                notice = nil
                savedID = nil
                savedEntry = nil
                dismiss()
            }
            Button(tr("Continuer", "Keep editing"), role: .cancel) {}
        } message: {
            Text(tr("Les observations non enregistrées seront perdues.", "Unsaved observations will be lost."))
        }
        .onAppear { refreshSavedEntry() }
    }

    /// The linked fiche may have been edited from Workspace or History while away.
    /// Reload the exact entry by ID so linked evidence keeps a valid snapshot.
    private func refreshSavedEntry() {
        guard let savedID else { return }
        do {
            let snapshot = try NativeWorkspaceStore.defaultStore().load()
            savedEntry = NativeIncidentLookup.auditEntry(id: savedID, in: snapshot)
            if savedEntry == nil {
                notice = tr("Fiche liée introuvable ou supprimée.", "Linked entry missing or deleted.")
            }
        } catch {
            notice = tr("Lecture de la fiche liée impossible.", "Unable to read the linked entry.")
        }
    }

    private func save() {
        do {
            let store = try NativeWorkspaceStore.defaultStore()
            let newID = UUID()
            let detail = zip(prompts, draft.observations).map { $0 + "\n" + $1 }.joined(separator: "\n\n")
            let body = scopeTitle + "\n" + draft.context + "\n\n" + detail + "\n\n" + draft.outcome
            let snapshot = try NativeWorkspace.edited(store.load(), group: .audit, replacing: nil,
                                                       title: draft.scenario.title(fr), body: body, newID: newID)
            try store.save(snapshot)
            guard let entry = NativeIncidentLookup.auditEntry(id: newID.uuidString, in: snapshot) else {
                notice = tr("Enregistrement impossible", "Unable to save")
                return
            }
            savedID = entry.id
            savedEntry = entry
            notice = tr("Fiche enregistrée ; résultat déclaré, non certifié.", "Entry saved; outcome self-reported, not certified.")
        } catch { notice = tr("Enregistrement impossible", "Unable to save") }
    }
}

enum NativeAuditSearch {
    static func matching(_ entries: [NativeWorkspace.Entry], query: String) -> [NativeWorkspace.Entry] {
        let words = query.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !words.isEmpty else { return entries }
        return entries.filter { entry in
            words.allSatisfy { word in
                entry.title.localizedStandardContains(word) ||
                entry.date.contains(word) ||
                entry.body.localizedStandardContains(word)
            }
        }
    }
}

private struct NativeIncidentHistory: View {
    let language: NativeShellLocale
    @State private var entries: [NativeWorkspace.Entry] = []
    @State private var query = ""
    @State private var failed = false
    private var fr: Bool { language.identifier == "fr" }

    var body: some View {
        let matches = NativeAuditSearch.matching(entries, query: query)
        VEKAIDSignatureList(editorial: true) {
            if failed {
                Text(fr ? "Impossible de lire les audits." : "Unable to read audits.")
                Button(fr ? "Réessayer" : "Retry", action: reload)
            } else if entries.isEmpty {
                Text(fr ? "Aucun incident ou audit enregistré." : "No incidents or audits saved.")
            } else if matches.isEmpty {
                Text(fr ? "Aucun résultat." : "No results.")
            } else {
                ForEach(matches) { entry in
                    NavigationLink {
                        NativeWorkspaceView(language: language, target: entry, targetGroup: .audit)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(verbatim: entry.title).font(.headline)
                            Text(verbatim: entry.date).font(.caption).foregroundStyle(.secondary)
                            Text(verbatim: entry.body).lineLimit(2)
                        }
                    }
                }
            }
        }
        .navigationTitle(fr ? "Incidents et audits" : "Incidents and audits")
        .searchable(text: $query, prompt: fr ? "Titre, date, observations" : "Title, date, observations")
        .onAppear(perform: reload)
    }

    private func reload() {
        do {
            let snapshot = try NativeWorkspaceStore.defaultStore().load()
            entries = snapshot[.audit]
            failed = false
        } catch {
            entries = []
            failed = true
        }
    }
}
