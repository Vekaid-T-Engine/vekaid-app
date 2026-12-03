import SwiftUI

struct NativeMissionEditor: View {
    @Environment(\.dismiss) private var dismiss
    let mission: Mission
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }
    let write: (Mission) -> Bool
    @State private var title: String
    @State private var outcome: String
    @State private var evidence: String
    @State private var completed: Bool
    @State private var context: String
    @State private var constraints: String
    @State private var acceptance: String
    @State private var tests: String
    @State private var failed = false

    init(mission: Mission, language: NativeShellLocale, write: @escaping (Mission) -> Bool) {
        self.mission = mission
        self.language = language
        self.write = write
        _title = State(initialValue: mission.title)
        _outcome = State(initialValue: mission.outcome ?? "")
        _evidence = State(initialValue: mission.evidence ?? "")
        _completed = State(initialValue: mission.completed)
        _context = State(initialValue: mission.context ?? "")
        _constraints = State(initialValue: mission.constraints ?? "")
        _acceptance = State(initialValue: mission.acceptance ?? "")
        _tests = State(initialValue: mission.tests ?? "")
    }

    private var updated: Mission? {
        NativeMissionChanges.edit(mission, title: title, outcome: outcome,
                                  evidence: evidence, completed: completed, context: context,
                                  constraints: constraints, acceptance: acceptance, tests: tests)
    }

    var body: some View {
        Form {
            Section(language.text(.missions)) {
                TextField(language.text(.missionTitle), text: $title)
                Toggle(language.text(.completedStatus), isOn: $completed)
            }
            Section(fr ? "Contexte" : "Context") {
                notes(fr ? "Contexte de la mission" : "Mission context", $context)
            }
            Section(fr ? "Résultat attendu" : "Expected outcome") {
                TextField(fr ? "Un résultat observable" : "An observable outcome", text: $outcome, axis: .vertical)
                    .lineLimit(2...5)
            }
            Section(fr ? "Exécution et vérification" : "Execution and verification") {
                notes(fr ? "Contraintes" : "Constraints", $constraints)
                notes(fr ? "Critères d’acceptation" : "Acceptance criteria", $acceptance)
                notes(fr ? "Tests" : "Tests", $tests)
            }
            Section(fr ? "Preuve" : "Evidence") {
                TextField(fr ? "Note, référence ou lien" : "Note, reference or link", text: $evidence, axis: .vertical)
                    .lineLimit(2...5)
                Text(fr ? "Aucun lien n’est ouvert automatiquement." : "Links are never opened automatically.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if updated == nil {
                Text(fr ? "Titre : 1 à 200 caractères. Chaque note : 4 000 caractères au plus." : "Title: 1 to 200 characters. Each note: up to 4,000 characters.")
                    .foregroundStyle(.secondary)
            }
            if failed {
                Text(fr ? "Échec de l’enregistrement. La mission n’a pas été modifiée." : "Could not save. The mission was not changed.")
            }
        }
        .navigationTitle(fr ? "Détail de mission" : "Mission details")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(fr ? "Enregistrer" : "Save") {
                    guard let updated else { return }
                    if write(updated) { dismiss() } else { failed = true }
                }.disabled(updated == nil || updated == mission)
            }
        }
    }
    private func notes(_ label: String, _ value: Binding<String>) -> some View {
        TextField(label, text: value, axis: .vertical)
            .lineLimit(2...5)
    }
}
