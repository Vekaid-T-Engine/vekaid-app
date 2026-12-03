import SwiftUI

struct NativeEcosystemView: View {
    private enum Area: String, CaseIterable {
        case project, agent, directory
    }
    @State private var area: Area = .project
    @State private var query: String
    @State private var catalog: NativeEcosystemCatalog?
    @State private var failed = false

    init(initialQuery: String = "", showAgents: Bool = false) {
        _area = State(initialValue: showAgents ? .agent : .project)
        _query = State(initialValue: initialQuery)
    }

    var body: some View {
        List {
            if let catalog {
                Section("Catalogue hors ligne") {
                    Text("Référence du \(catalog.observed). Les rôles sont des définitions, pas un état d’activité en direct.")
                        .foregroundStyle(.secondary)
                    Picker("Parcours", selection: $area) {
                        Text("Projets").tag(Area.project)
                        Text("Agents").tag(Area.agent)
                        Text("Registre").tag(Area.directory)
                    }
                }
                switch area {
                case .project:
                    let matches = catalog.projects.filter { self.matches($0.name, $0.group, $0.stage, $0.summary) }
                    Section("Projets") {
                        if matches.isEmpty { Text("Aucun résultat.") }
                        ForEach(matches) { p in
                            NavigationLink {
                                List {
                                    Section("Périmètre") { Text(verbatim: p.summary) }
                                    Section("Priorité et état de la référence") {
                                        Text(verbatim: p.lead)
                                        Text(verbatim: p.stage).foregroundStyle(.secondary)
                                    }
                                }.navigationTitle(p.name)
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(verbatim: p.name).font(.headline)
                                    Text(verbatim: p.group).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                case .agent:
                    let matches = catalog.roles.filter { self.matches($0.title, $0.provider, $0.about) }
                    Section("Rôles documentés") {
                        if matches.isEmpty { Text("Aucun résultat.") }
                        ForEach(matches) { r in
                            NavigationLink {
                                List {
                                    Section("Mission") { Text(verbatim: r.about) }
                                    Section("Entrées") { Text(verbatim: r.inputs) }
                                    Section("Résultats attendus") { Text(verbatim: r.outputs) }
                                    Section("Exemple") { Text(verbatim: r.example) }
                                }.navigationTitle(r.title)
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(verbatim: r.title).font(.headline)
                                    Text(verbatim: r.provider).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                case .directory:
                    Section {
                        NavigationLink {
                            NativePublicPlaybookView()
                        } label: {
                            Label("Référentiel public hors ligne", systemImage: "book.closed")
                        }
                    }
                    Section("Dossiers de référence") {
                        ForEach(catalog.folders.filter { self.matches($0.name, $0.description) }) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: row.name).font(.headline)
                                Text(verbatim: row.description).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Section("Entrées de documentation") {
                        ForEach(catalog.files.filter { self.matches($0.label, $0.path) }) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: row.label).font(.headline)
                                Text(verbatim: row.branch + " / " + row.path)
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } else if failed {
                Text("Le catalogue hors ligne n’est pas accessible.")
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Écosystème")
        .searchable(text: $query, prompt: Text("Rechercher dans le catalogue"))
        .task {
            do { catalog = try NativeEcosystemCatalog.local() }
            catch { failed = true }
        }
    }

    private func matches(_ values: String...) -> Bool {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty || values.contains { $0.localizedStandardContains(term) }
    }
}
