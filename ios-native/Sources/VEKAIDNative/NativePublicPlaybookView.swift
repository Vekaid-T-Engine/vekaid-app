import SwiftUI

struct NativePublicPlaybookView: View {
    @State private var document: NativePublicPlaybook?
    @State private var failed = false
    @State private var query = ""

    var body: some View {
        List {
            if let document {
                Section("Provenance") {
                    Text(verbatim: document.scope)
                    Text("Version \(document.version) · \(document.updated)")
                        .foregroundStyle(.secondary)
                }
                Section("Chapitres") {
                    let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
                    let matches = document.chapters.filter {
                        term.isEmpty || $0.title.localizedStandardContains(term) || $0.body.localizedStandardContains(term)
                    }
                    if matches.isEmpty { Text("Aucun chapitre ne correspond à la recherche.") }
                    ForEach(matches) { chapter in
                        NavigationLink {
                            ScrollView {
                                VStack(alignment: .leading, spacing: 16) {
                                    Text(verbatim: chapter.title).font(.title2.bold())
                                        .accessibilityAddTraits(.isHeader)
                                    Text(verbatim: chapter.body).textSelection(.enabled)
                                }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                            }.navigationTitle("Chapitre")
                        } label: { Text(verbatim: chapter.title) }
                    }
                }
            } else if failed {
                Text("La synthèse publique n’a pas pu être ouverte.")
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Référentiel public")
        .searchable(text: $query, prompt: Text("Rechercher dans les chapitres"))
        .task {
            do { document = try NativePublicPlaybook.local() }
            catch { failed = true }
        }
    }
}
