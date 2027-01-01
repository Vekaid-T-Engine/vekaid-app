import SwiftUI
import UniformTypeIdentifiers

struct NativeGitHubSnapshotView: View {
    let language: NativeShellLocale
    @Binding var snapshot: NativeGitHubSnapshot?
    @State private var importing = false
    @State private var failure = false
    @State private var query = ""

    private func copy(_ key: NativeGitHubSnapshotCopy.Key) -> String {
        NativeGitHubSnapshotCopy.text(key, language.identifier)
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            VEKAIDSection("GitHub") {
                Link(destination: NativeGitHubSnapshot.publicRepository) {
                    Label(copy(.publicRepo), systemImage: "arrow.up.right.square")
                }
                Button { importing = true } label: {
                    Label(copy(.importJSON), systemImage: "tray.and.arrow.down")
                }
                NavigationLink {
                    GitHubAuthView(language: language)
                } label: {
                    Label(GitHubAuthCopy.text(.account, language.identifier), systemImage: "person.badge.key")
                }
                .accessibilityIdentifier("github-snapshot-account")
                NavigationLink {
                    NativeEcosystemView(language: language, showDirectory: true)
                } label: {
                    Label(NativeEcosystemCopy.text(.registry, language.identifier), systemImage: "folder")
                }
                .accessibilityIdentifier("github-open-offline-directory")
                Text(copy(.localOnly))
                    .foregroundStyle(.secondary)
                if failure { Text(copy(.rejected)) }
            }
            if let snapshot {
                VEKAIDSection(copy(.localSnapshot)) {
                    Text(verbatim: snapshot.repository)
                    if let observed = snapshot.observationDate {
                        LabeledContent(copy(.date)) {
                            Text(observed, format: .dateTime.day().month().year().hour().minute())
                        }
                    }
                    let entries = filtered(snapshot.pullRequests)
                    if entries.isEmpty {
                        Text(query.isEmpty ? copy(.empty) : copy(.noResults))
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
                    Button(copy(.close)) {
                        self.snapshot = nil
                        query = ""
                        failure = false
                    }
                }
            }
        }
        .navigationTitle("GitHub")
        .searchable(text: $query, prompt: Text(copy(.search)))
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
