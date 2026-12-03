import SwiftUI

struct NativeLocalProfileView: View {
    @AppStorage(NativeLocalProfile.storageKey) private var data = Data()
    @State private var alias = ""
    @State private var focus = ""
    @State private var loaded = false
    @State private var blocked = false
    @State private var saved = false
    @State private var confirmDelete = false

    private var candidate: NativeLocalProfile? { try? NativeLocalProfile.make(alias: alias, focus: focus) }

    var body: some View {
        Form {
            Section("Profil sur cet appareil") {
                Text("Ce profil n’est pas un compte. Aucun identifiant ni donnée n’est envoyé.")
                    .foregroundStyle(.secondary)
                TextField("Nom d’affichage", text: $alias).disabled(blocked)
                TextField("Objectif de travail", text: $focus).disabled(blocked)
                if blocked {
                    Text("Impossible de lire le profil. Le profil existant n’a pas été modifié.")
                } else {
                    Button("Enregistrer le profil") {
                        guard let candidate,
                              let encoded = try? JSONEncoder().encode(candidate) else { return }
                        data = encoded
                        saved = true
                    }.disabled(!loaded || candidate == nil)
                    if saved { Text("Profil local enregistré.").foregroundStyle(.secondary) }
                }
            }
            if !data.isEmpty && !blocked {
                Section {
                    Button("Retirer le profil de cet appareil", role: .destructive) { confirmDelete = true }
                }
            }
        }
        .navigationTitle("Profil local")
        .confirmationDialog("Retirer uniquement le profil local ?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Retirer le profil", role: .destructive) {
                alias = ""; focus = ""; data = Data(); saved = false
            }
        }
        .task {
            guard !loaded else { return }
            defer { loaded = true }
            guard !data.isEmpty else { return }
            do {
                let profile = try NativeLocalProfile.decode(data)
                alias = profile.alias; focus = profile.focus
            } catch { blocked = true }
        }
    }
}
