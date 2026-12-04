import SwiftUI
import UniformTypeIdentifiers

struct NativeGitHubSnapshotView: View {
    let language: NativeShellLocale
    @State private var snapshot: NativeGitHubSnapshot?
    @State private var importing = false
    @State private var failure = false
    @State private var query = ""

    var body: some View {
        List {
            Section("GitHub") {
                Link(destination: NativeGitHubSnapshot.publicRepository) {
                    Label("Dépôt public VEKAID", systemImage: "arrow.up.right.square")
                }
                Button { importing = true } label: {
                    Label("Importer un instantané JSON", systemImage: "tray.and.arrow.down")
                }
                NavigationLink {
                    GitHubAuthView(language: language)
                } label: {
                    Label(GitHubAuthCopy.text(.account, language.identifier), systemImage: "person.badge.key")
                }
                .accessibilityIdentifier("github-snapshot-account")
                .accessibilityIdentifier("github-snapshot-account")
                Text(language.identifier == "fr"
                     ? "Les instantanés importés restent locaux. La connexion GitHub ne les synchronise pas."
                     : "Imported snapshots stay local. Signing in to GitHub does not sync them.")
                    .foregroundStyle(.secondary)
                if failure { Text("Instantané refusé. Les données déjà ouvertes sont conservées.") }
            }
            if let snapshot {
                Section("Instantané local · non synchronisé") {
                    Text(verbatim: snapshot.repository)
                    if let observed = snapshot.observationDate {
                        LabeledContent("Date de l’observation") {
                            Text(observed, format: .dateTime.day().month().year().hour().minute())
                        }
                    }
                    let entries = filtered(snapshot.pullRequests)
                    if entries.isEmpty {
                        Text(query.isEmpty ? "Aucune pull request dans ce fichier." : "Aucun résultat.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(entries) { item in
                        Link(destination: item.url) {
                            VStack(alignment: .leading, spacing: 5) {
                                Label("#\(item.number)", systemImage: "arrow.up.right.square")
                                    .font(.subheadline.monospacedDigit())
                                Text(verbatim: item.title).font(.headline)
                                Text(verbatim: item.status).foregroundStyle(.secondary).font(.caption)
                            }.padding(.vertical, 4)
                        }
                    }
                    Button("Fermer l’instantané") {
                        self.snapshot = nil
                        query = ""
                        failure = false
                    }
                }
            }
        }
        .navigationTitle("GitHub")
        .searchable(text: $query, prompt: Text("Rechercher une pull request"))
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                snapshot = try NativeGitHubSnapshot.read(from: result.get())
                failure = false
            } catch {
                if (error as? CocoaError)?.code != .userCancelled { failure = true }
            }
        }
    }

    private func filtered(_ entries: [NativeGitHubSnapshot.PullRequest]) -> [NativeGitHubSnapshot.PullRequest] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return entries }
        return entries.filter {
            $0.title.localizedStandardContains(term) || $0.status.localizedStandardContains(term)
                || String($0.number).contains(term.trimmingCharacters(in: CharacterSet(charactersIn: "#")))
        }
    }
}
