import SwiftUI
import UniformTypeIdentifiers

struct NativeLegacyWorkshopView: View {
    private enum Area: String, CaseIterable {
        case lab, architecture, notes, flow, portfolio
    }

    let language: NativeShellLocale
    @State private var area: Area = .lab
    @State private var store: NativeLegacyWorkshopStore?
    @State private var state: NativeLegacyWorkshop.State?
    @State private var text = ""
    @State private var explanation = ""
    private struct Removal: Identifiable {
        let id = UUID()
        let baseline: NativeLegacyWorkshop.State
        let index: Int
        let portfolio: Bool
    }

    @State private var choosing = false
    @State private var confirmExport = false
    @State private var exporting = false
    @State private var exportDocument: WorkshopDocument?
    @State private var pendingRemoval: Removal?
    @State private var busy = false
    @State private var preview: NativeLegacyWorkshop.Plan?
    @State private var notice: String?

    private var french: Bool { language.identifier == "fr" }
    private func tr(_ fr: String, _ en: String) -> String { french ? fr : en }
    static func title(_ language: NativeShellLocale) -> String {
        language.identifier == "fr" ? "Atelier pratique" : "Practice workshop"
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Entraîne-toi, garde une trace de ce que tu apprends et prépare des exemples de projets. Cet atelier reprend les outils de l’ancienne version Web. Tes données restent sur cet appareil.",
                        "Practice, keep track of what you learn and prepare project examples. This workshop brings forward tools from the original Web edition. Your data stays on this device."))
                    .foregroundStyle(.secondary)
                if state != nil {
                    Picker(tr("Que veux-tu faire ?", "What do you want to do?"), selection: $area) {
                        Text(tr("Mini-lab", "Mini-lab")).tag(Area.lab)
                        Text("Architecture").tag(Area.architecture)
                        Text(tr("Revues de code", "Code reviews")).tag(Area.notes)
                        Text(tr("Journal des actions", "Action journal")).tag(Area.flow)
                        Text(tr("Portfolio", "Portfolio")).tag(Area.portfolio)
                    }
                    .onChange(of: area) { _ in text = ""; explanation = "" }
                }
            }
            if let state {
                Section {
                    Text(areaGuide).foregroundStyle(VEKAIDTheme.ink)
                } header: {
                    Text(tr("Comment commencer", "How to start"))
                }
                switch area {
                case .lab: labs(state)
                case .architecture: architecture
                case .notes: notes(state)
                case .flow: journal(state.flow, portfolio: false)
                case .portfolio: journal(state.proof, portfolio: true)
                }
                Section {
                    Button(tr("Importer un atelier", "Import a workshop")) { choosing = true }
                        .disabled(busy)
                        .accessibilityIdentifier("native-legacy-workshop-import")
                    Button(tr("Exporter cet atelier", "Export this workshop")) { confirmExport = true }
                        .disabled(busy)
                        .accessibilityIdentifier("native-legacy-workshop-export")
                        .confirmationDialog(tr("Exporter une copie JSON ?", "Export a JSON copy?"), isPresented: $confirmExport,
                                            titleVisibility: .visible) {
                            Button(tr("Choisir où enregistrer", "Choose where to save"), action: prepareExport)
                        } message: {
                            Text(tr("La copie n’est pas chiffrée et peut contenir tes notes, extraits de code et preuves. Enregistre-la dans un emplacement privé.",
                                    "The copy is not encrypted and may contain your notes, code snippets and evidence. Save it somewhere private."))
                        }
                    Text(tr("Sauvegardes Web ou iOS de cet atelier uniquement ; les entrées présentes sont conservées.",
                            "Web or iOS backup of this workshop only; existing entries are kept."))
                        .foregroundStyle(.secondary)
                }
            } else if notice == nil {
                ProgressView()
            }
            if let notice { Text(notice).foregroundStyle(.secondary) }
        }
        .navigationTitle(Self.title(language))
        .task {
            do {
                let onDisk = try NativeLegacyWorkshopStore.appStore()
                state = try onDisk.load()
                store = onDisk
            } catch {
                notice = tr("Atelier illisible. Aucune donnée modifiée.", "Workshop unavailable. No data was changed.")
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard let baseline = state, case .success(let url) = result else { return }
            busy = true
            notice = nil
            Task { @MainActor in
                defer { busy = false }
                do {
                    preview = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        return try NativeLegacyWorkshop.plan(AcademyWebImport.readSelectedFile(url), current: baseline)
                    }.value
                } catch NativeLegacyWorkshop.Rejection.absent {
                    notice = tr("Cette sauvegarde ne contient pas l’atelier historique.", "This backup does not contain the legacy workshop.")
                } catch {
                    notice = tr("Import refusé. Aucune donnée modifiée.", "Import refused. No data was changed.")
                }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: "vekaid-atelier") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: notice = tr("Copie de l’atelier exportée.", "Workshop copy exported.")
            case .failure: notice = tr("Export non terminé.", "Export not completed.")
            }
        }
        .alert(item: $pendingRemoval) { item in
            Alert(title: Text(tr("Retirer cette entrée locale ?", "Remove this local entry?")),
                  message: Text(tr("Les sauvegardes et données Web ne sont pas modifiées.", "Backups and Web data are unchanged.")),
                  primaryButton: .destructive(Text(tr("Retirer", "Remove"))) {
                      var next = item.baseline
                      if item.portfolio { next.proof.remove(at: item.index) }
                      else { next.flow.remove(at: item.index) }
                      commit(next, baseline: item.baseline)
                  },
                  secondaryButton: .cancel())
        }
        .confirmationDialog(tr("Aperçu de l’import", "Import preview"), isPresented:
            Binding(get: { preview != nil }, set: { if !$0 { preview = nil } }),
            titleVisibility: .visible, presenting: preview) { plan in
            if plan.added > 0 {
                Button(tr("Ajouter sans écraser", "Add without overwriting")) {
                    commit(plan.result, baseline: plan.baseline)
                }
            }
            Button(tr("Fermer", "Close"), role: .cancel) { preview = nil }
        } message: { plan in
            Text(tr("\(plan.added) ajouts, \(plan.kept) entrées existantes conservées.",
                    "\(plan.added) additions, \(plan.kept) existing entries kept."))
        }
    }

    private var areaGuide: String {
        switch area {
        case .lab: return tr("Choisis une réponse à chaque question, lis la correction et recommence si nécessaire. Tu peux t’exercer sans modifier ton ordinateur.", "Choose an answer, read the feedback and retry if needed. No changes to your computer are required.")
        case .architecture: return tr("Ouvre une rubrique pour comprendre comment les outils et les projets s’organisent. Ce schéma est pédagogique, pas une connexion à tes systèmes.", "Open a topic to understand how tools and projects fit together. This is a learning map, not a connection to your systems.")
        case .notes: return tr("Colle un court extrait non confidentiel, explique son rôle puis enregistre ta revue. Exemple : décris pourquoi une condition évite une erreur.", "Paste a short non-confidential excerpt, explain its purpose and save your review. Example: explain how a condition prevents an error.")
        case .flow: return tr("Après une tâche, écris ce que tu as fait, le résultat observé et la prochaine étape. Exemple : DNS vérifié, résolution correcte, tester le navigateur.", "After a task, write what you did, the observed result and next step. Example: checked DNS, resolution works, test the browser.")
        case .portfolio: return tr("Crée une étude de cas : problème, contribution, résultat et preuve non confidentielle. Exemple : un tableau de test et ce qu’il démontre.", "Create a case study: problem, contribution, result and non-confidential evidence. Example: a test table and what it demonstrates.")
        }
    }

    @ViewBuilder private func labs(_ current: NativeLegacyWorkshop.State) -> some View {
        Section {
            Text(tr("Réponses correctes : \(NativeLegacyWorkshop.correctAnswers(current))/4. Ce n’est pas une certification.",
                    "Correct answers: \(NativeLegacyWorkshop.correctAnswers(current))/4. This is not a certification."))
        }
        ForEach(questions.indices, id: \.self) { i in
            let q = questions[i]
            VEKAIDSection(q.subject) {
                Text(q.prompt)
                ForEach(q.options.indices, id: \.self) { answer in
                    Button {
                        var next = current
                        next.answers[String(i)] = answer
                        commit(next, baseline: current)
                    } label: {
                        Label(q.options[answer], systemImage: current.answers[String(i)] == answer ? "largecircle.fill.circle" : "circle")
                    }.accessibilityIdentifier("native-workshop-answer-\(i)-\(answer)")
                }
                if let answer = current.answers[String(i)] {
                    Text((answer == q.correct ? tr("Correct. ", "Correct. ") : tr("À revoir. ", "Try again. ")) + q.reason)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var architecture: some View {
        Section {
            Text(tr("Carte conceptuelle : relations à vérifier dans les dépôts, pas un état des systèmes.",
                    "Conceptual map: relationships to check in the repositories, not system status."))
                .foregroundStyle(.secondary)
            DisclosureGroup("Mission Control") { Text(tr("Missions → Agents → GitHub", "Missions → Agents → GitHub")) }
            DisclosureGroup("Core Instructions") { Text(tr("Instructions → Agents", "Instructions → Agents")) }
            DisclosureGroup("Production Lab") { Text("Production → Unreal Engine") }
            DisclosureGroup("Systems Lab") { Text(tr("Systèmes → Réseaux → Sécurité", "Systems → Networks → Security")) }
        }
    }

    @ViewBuilder private func notes(_ current: NativeLegacyWorkshop.State) -> some View {
        VEKAIDSection(tr("Nouvelle revue locale", "New local review")) {
            TextField(tr("Extrait de code", "Code excerpt"), text: $text, axis: .vertical)
                .textInputAutocapitalization(.never).autocorrectionDisabled().privacySensitive()
            TextField(tr("Explication technique", "Technical explanation"), text: $explanation, axis: .vertical)
                .privacySensitive()
            Button(tr("Enregistrer la revue", "Save review")) {
                var next = current
                next.notes.append(.init(code: text, explanation: explanation))
                if commit(next, baseline: current) { text = ""; explanation = "" }
            }.disabled(!NativeLegacyWorkshop.validText(text) || !NativeLegacyWorkshop.validText(explanation))
        }
        ForEach(current.notes.indices, id: \.self) { i in
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: current.notes[i].code).font(.body.monospaced())
                Text(verbatim: current.notes[i].explanation).foregroundStyle(.secondary)
            }.privacySensitive()
        }
    }

    @ViewBuilder private func journal(_ rows: [NativeLegacyWorkshop.Entry], portfolio: Bool) -> some View {
        VEKAIDSection(portfolio ? tr("Nouvelle étude de cas", "New case study") : tr("Nouvelle action", "New action")) {
            TextField(portfolio ? tr("Projet, contribution, preuve et limites", "Project, contribution, evidence and limits") :
                        tr("Action, résultat et prochaine étape", "Action, result and next step"),
                      text: $text, axis: .vertical).privacySensitive()
            Button(tr("Ajouter", "Add")) {
                guard let current = state else { return }
                let row = NativeLegacyWorkshop.Entry(text: text, date: NativeLegacyWorkshop.dateFormatter().string(from: .now))
                var next = current
                if portfolio { next.proof.append(row) } else { next.flow.append(row) }
                if commit(next, baseline: current) { text = "" }
            }.disabled(!NativeLegacyWorkshop.validText(text))
        }
        ForEach(rows.indices, id: \.self) { i in
            VStack(alignment: .leading, spacing: 5) {
                Text(verbatim: rows[i].text).privacySensitive()
                Text(verbatim: String(rows[i].date.prefix(10))).font(.caption).foregroundStyle(.secondary)
                Button(tr("Retirer", "Remove"), role: .destructive) {
                    guard let current = state else { return }
                    pendingRemoval = Removal(baseline: current, index: i, portfolio: portfolio)
                }.buttonStyle(.borderless)
            }
        }
    }

    private func prepareExport() {
        guard let current = state else { return }
        do {
            exportDocument = WorkshopDocument(bytes: try NativeLegacyWorkshop.export(current))
            exporting = true
        } catch {
            notice = tr("Export refusé. Aucune donnée modifiée.", "Export refused. No data was changed.")
        }
    }

    @discardableResult private func commit(_ candidate: NativeLegacyWorkshop.State, baseline: NativeLegacyWorkshop.State) -> Bool {
        guard let store else { return false }
        do {
            try store.save(candidate, replacing: baseline)
            state = candidate
            notice = nil
            return true
        } catch {
            notice = tr("Enregistrement refusé. Recharge l’atelier ou vérifie la taille des données.",
                        "Save refused. Reopen the workshop or check the data size.")
            return false
        }
    }

    private struct Question {
        let subject, prompt: String
        let options: [String]
        let correct: Int
        let reason: String
    }

    private var questions: [Question] {
        [
            Question(subject: "Git", prompt: tr("Quel objet Git représente un instantané du projet ?", "Which Git object represents a project snapshot?"), options: [tr("Un commit", "A commit"), tr("Une issue", "An issue"), tr("Un quota", "A quota")], correct: 0, reason: tr("Un commit référence un arbre de fichiers et ses parents.", "A commit points to a file tree and its parents.")),
            Question(subject: "JavaScript", prompt: tr("Quel mécanisme permet de réagir à un clic ?", "Which mechanism responds to a click?"), options: ["JSON.parse", "addEventListener", "localStorage"], correct: 1, reason: tr("Un écouteur reçoit un événement et déclenche une fonction.", "A listener receives an event and calls a function.")),
            Question(subject: tr("Sécurité", "Security"), prompt: tr("Comment afficher du texte JSON non fiable ?", "How do you display untrusted JSON as text?"), options: ["innerHTML", "eval", "textContent"], correct: 2, reason: tr("textContent affiche le texte sans interpréter du HTML.", "textContent displays text without interpreting HTML.")),
            Question(subject: "DevOps", prompt: tr("Quelle preuve est la plus utile après une correction ?", "Which evidence is most useful after a fix?"), options: [tr("Un test reproductible", "A reproducible test"), tr("Une promesse", "A promise"), tr("Une capture seule", "A screenshot alone")], correct: 0, reason: tr("Un test reproductible permet de vérifier le comportement.", "A reproducible test lets you verify the behavior."))
        ]
    }
}

private struct WorkshopDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let bytes: Data

    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents,
              (1...AcademyWebImport.maxBytes).contains(bytes.count) else { throw CocoaError(.fileReadCorruptFile) }
        self.bytes = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}
