import SwiftUI

struct NativeIncidentNotebookView: View {
    let language: NativeShellLocale
    @State private var scenario: Scenario = .slow
    private enum Scope { case unknown, individual, shared }
    @State private var scope: Scope = .unknown
    @State private var step = 0
    @State private var observations: [String] = Array(repeating: "", count: 4)
    @State private var context = ""
    @State private var outcome = ""
    @State private var notice: String?
    @State private var savedEntry: NativeWorkspace.Entry?
    @Environment(\.dismiss) private var dismiss
    @State private var confirmExit = false
    private var dirty: Bool {
        !saved && (step > 0 || !context.isEmpty || !outcome.isEmpty || observations.contains { !$0.isEmpty } || scope != .unknown || scenario != .slow)
    }
    private var saved: Bool { savedEntry != nil }
    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ a: String, _ b: String) -> String { fr ? a : b }

    private enum Scenario: String, CaseIterable, Identifiable {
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

    private var prompts: [String] {
        var list = scenario.questions(fr)
        guard scope != .unknown else { return list }
        if scope == .shared {
            list[1] = tr("Délimite les services touchés et l’heure de début. Consulte les alertes internes sans collecter d’identifiants.", "Record affected services and onset time. Check internal alerts without collecting identifiers.")
            list[2] = tr("Cherche un incident collectif ouvert. Transmets l’impact au responsable du service avant toute intervention individuelle.", "Check for an existing outage. Report impact to the service owner before individual action.")
            list[3] = tr("Le responsable confirme-t-il la reprise ? Note la vérification des utilisateurs ou la prochaine échéance de suivi.", "Has the owner confirmed recovery? Record user verification or the next follow-up time.")
        } else {
            list[1] = tr("Compare avec un poste fonctionnel autorisé. ", "Compare with an authorized working device. ") + list[1]
        }
        return list
    }

    private var scopeTitle: String {
        switch scope {
        case .unknown: return tr("Périmètre inconnu", "Unknown scope")
        case .individual: return tr("Cas isolé", "Individual issue")
        case .shared: return tr("Incident collectif", "Shared incident")
        }
    }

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
                Picker(tr("Incident", "Incident"), selection: $scenario) {
                    ForEach(Scenario.allCases) { item in Text(item.title(fr)).tag(item) }
                }.disabled(step > 0 || !observations.allSatisfy(\.isEmpty))
                Picker(tr("Périmètre", "Scope"), selection: $scope) {
                    Text(tr("À déterminer", "Unknown")).tag(Scope.unknown)
                    Text(tr("Cas isolé", "Individual")).tag(Scope.individual)
                    Text(tr("Plusieurs utilisateurs", "Multiple users")).tag(Scope.shared)
                }.disabled(step > 0 || observations.dropFirst().contains { !$0.isEmpty })
                TextField(tr("Contexte non confidentiel", "Non-confidential context"), text: $context, axis: .vertical).disabled(saved)
            }
            if step < 4 {
                Section {
                    ProgressView(value: Double(step + 1), total: 4)
                    Text(prompts[step]).font(.headline)
                    TextField(tr("Observations", "Observations"), text: $observations[step], axis: .vertical)
                        .lineLimit(3...6)
                    Button(tr("Étape suivante", "Next step")) { step += 1 }
                        .disabled(observations[step].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || observations[step].utf16.count > 1800)
                    if step > 0 { Button(tr("Précédent", "Previous")) { step -= 1 } }
                }
            } else {
                Section {
                    TextField(tr("Résultat, cause probable ou escalade", "Outcome, probable cause or escalation"), text: $outcome, axis: .vertical).disabled(saved)
                    Button(tr("Enregistrer dans Workspace", "Save in Workspace")) { save() }
                        .disabled(saved || outcome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || outcome.utf16.count > 1800 || context.utf16.count > 1800)
                    if !saved { Button(tr("Revoir les observations", "Review observations")) { step = 3 } }
                    if let notice { Text(notice).font(.footnote) }
                    if saved {
                        Button(tr("Nouvel incident", "New incident")) {
                            step = 0
                            observations = Array(repeating: "", count: 4)
                            context = ""
                            outcome = ""
                            notice = nil
                            savedEntry = nil
                            scope = .unknown
                            scenario = .slow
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
        .navigationBarBackButtonHidden(dirty)
        .interactiveDismissDisabled(dirty)
        .toolbar {
            if dirty {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("Retour", "Back")) { confirmExit = true }
                }
            }
        }
        .confirmationDialog(tr("Quitter sans enregistrer l’incident ?", "Leave without saving this incident?"), isPresented: $confirmExit, titleVisibility: .visible) {
            Button(tr("Abandonner", "Discard"), role: .destructive) { dismiss() }
            Button(tr("Continuer le diagnostic", "Keep diagnosing"), role: .cancel) {}
        }
    }

    private func save() {
        do {
            let store = try NativeWorkspaceStore.defaultStore()
            let detail = zip(prompts, observations).map { $0 + "\n" + $1 }.joined(separator: "\n\n")
            let body = scopeTitle + "\n" + context + "\n\n" + detail + "\n\n" + outcome
            let entryID = UUID()
            let snapshot = try NativeWorkspace.edited(store.load(), group: .audit, replacing: nil,
                                                       title: scenario.title(fr), body: body, newID: entryID)
            try store.save(snapshot)
            savedEntry = snapshot[.audit].first { $0.id == entryID.uuidString }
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
