import SwiftUI

struct NativeMissionEditor: View {
    @Environment(\.dismiss) private var dismiss
    let mission: Mission
    let write: (Mission) -> Bool
    @State private var title: String
    @State private var outcome: String
    @State private var evidence: String
    @State private var completed: Bool
    @State private var failed = false

    init(mission: Mission, write: @escaping (Mission) -> Bool) {
        self.mission = mission
        self.write = write
        _title = State(initialValue: mission.title)
        _outcome = State(initialValue: mission.outcome ?? "")
        _evidence = State(initialValue: mission.evidence ?? "")
        _completed = State(initialValue: mission.completed)
    }

    private var updated: Mission? {
        NativeMissionChanges.edit(mission, title: title, outcome: outcome,
                                  evidence: evidence, completed: completed)
    }

    var body: some View {
        Form {
            Section("Mission") {
                TextField("Titre", text: $title)
                Toggle("Terminée", isOn: $completed)
            }
            Section("Résultat attendu") {
                TextField("Un résultat observable", text: $outcome, axis: .vertical)
                    .lineLimit(2...5)
            }
            Section("Preuve") {
                TextField("Note, référence ou lien", text: $evidence, axis: .vertical)
                    .lineLimit(2...5)
                Text("Le texte reste local. Aucun lien n’est ouvert automatiquement.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if updated == nil {
                Text("Raccourcissez les champs : le titre doit contenir 1 à 200 caractères, les notes 4 000 au plus.")
                    .foregroundStyle(.secondary)
            }
            if failed {
                Text("Enregistrement impossible. La mission existante n’a pas été modifiée.")
            }
        }
        .navigationTitle("Détail de mission")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Enregistrer") {
                    guard let updated else { return }
                    if write(updated) { dismiss() } else { failed = true }
                }.disabled(updated == nil || updated == mission)
            }
        }
    }
}
