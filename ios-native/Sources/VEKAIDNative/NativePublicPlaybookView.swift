import SwiftUI

struct NativePublicPlaybookView: View {
    @Environment(\.locale) private var locale
    @State private var document: NativePublicPlaybook?
    @State private var failed = false
    @State private var query = ""

    private var code: String { NativeShellLocale.resolve("", systemIdentifier: locale.identifier).identifier }

    var body: some View {
        VEKAIDSignatureList {
            if let document {
                VEKAIDSection(NativePublicPlaybookCopy.text(.provenance, code)) {
                    Text(NativePublicPlaybookCopy.text(.disclosure, code))
                    Text(verbatim: document.version + " · " + document.updated)
                        .foregroundStyle(.secondary)
                }
                VEKAIDSection(NativePublicPlaybookCopy.text(.chapters, code)) {
                    let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
                    let matches = document.chapters.filter {
                        term.isEmpty || $0.title.localizedStandardContains(term) || $0.body.localizedStandardContains(term)
                    }
                    if matches.isEmpty { Text(NativeEcosystemCopy.text(.empty, code)) }
                    ForEach(matches) { chapter in
                        NavigationLink {
                            ScrollView {
                                VStack(alignment: .leading, spacing: 16) {
                                    Text(verbatim: chapter.title).font(.title2.bold())
                                        .accessibilityAddTraits(.isHeader)
                                    Text(verbatim: chapter.body).textSelection(.enabled)
                                }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                            }.navigationTitle(NativePublicPlaybookCopy.text(.chapters, code))
                        } label: { Text(verbatim: chapter.title) }
                    }
                }
            } else if failed {
                Text(NativePublicPlaybookCopy.text(.unavailable, code))
            } else {
                ProgressView()
            }
        }
        .navigationTitle(NativeEcosystemCopy.text(.playbook, code))
        .searchable(text: $query, prompt: Text(NativePublicPlaybookCopy.text(.search, code)))
        .task {
            do { document = try NativePublicPlaybook.local() }
            catch { failed = true }
        }
    }
}
