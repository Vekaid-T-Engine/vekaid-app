import SwiftUI

struct NativeEcosystemView: View {
    private enum Area: String, CaseIterable {
        case project, agent, directory
    }
    let language: NativeShellLocale
    private let directoryOnly: Bool
    @State private var area: Area = .project
    @State private var directoryFilter: NativeEcosystemCatalog.DirectoryFilter = .all
    @State private var query: String
    @State private var catalog: NativeEcosystemCatalog?
    @State private var failed = false

    init(language: NativeShellLocale, initialQuery: String = "", showAgents: Bool = false, showDirectory: Bool = false) {
        self.language = language
        self.directoryOnly = showDirectory
        _area = State(initialValue: showDirectory ? .directory : (showAgents ? .agent : .project))
        _query = State(initialValue: initialQuery)
    }

    private func copy(_ key: NativeEcosystemCopy.Key) -> String {
        NativeEcosystemCopy.text(key, language.identifier)
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            if let catalog {
                VEKAIDSection(copy(.catalog)) {
                    Text(copy(.source))
                        .foregroundStyle(.secondary)
                    Text(verbatim: catalog.observed).font(.footnote).monospacedDigit()
                    if !directoryOnly {
                        Picker(copy(.selector), selection: $area) {
                            Text(copy(.projects)).tag(Area.project)
                            Text(copy(.agents)).tag(Area.agent)
                            Text(copy(.registry)).tag(Area.directory)
                        }
                    }
                }
                switch area {
                case .project:
                    let matches = catalog.projects.filter { self.matches($0.name, $0.group, $0.stage, $0.summary) }
                    VEKAIDSection(copy(.projects)) {
                        if matches.isEmpty { Text(copy(.empty)) }
                        ForEach(matches) { p in
                            NavigationLink {
                                VEKAIDSignatureList(editorial: true) {
                                    VEKAIDSection(copy(.scope)) { Text(verbatim: p.summary) }
                                    VEKAIDSection(copy(.status)) {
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
                    VEKAIDSection(copy(.roles)) {
                        if matches.isEmpty { Text(copy(.empty)) }
                        ForEach(matches) { r in
                            NavigationLink {
                                VEKAIDSignatureList(editorial: true) {
                                    VEKAIDSection(copy(.mission)) { Text(verbatim: r.about) }
                                    VEKAIDSection(copy(.inputs)) { Text(verbatim: r.inputs) }
                                    VEKAIDSection(copy(.outputs)) { Text(verbatim: r.outputs) }
                                    VEKAIDSection(copy(.sample)) { Text(verbatim: r.example) }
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
                    if !directoryOnly {
                        Section {
                            NavigationLink {
                                NativePublicPlaybookView()
                            } label: {
                                Label(copy(.playbook), systemImage: "book.closed")
                            }
                        }
                    }
                    let inventory = catalog.directory(matching: query, filter: directoryFilter)
                    Section {
                        Picker(copy(.referenceType), selection: $directoryFilter) {
                            Text(copy(.allReferences)).tag(NativeEcosystemCatalog.DirectoryFilter.all)
                            Text(copy(.folders)).tag(NativeEcosystemCatalog.DirectoryFilter.folders)
                            Text(copy(.documents)).tag(NativeEcosystemCatalog.DirectoryFilter.files)
                        }
                        .accessibilityIdentifier("ecosystem-directory-filter")
                        LabeledContent(copy(.resultsShown)) {
                            let count = inventory.folders.count + inventory.files.count
                            Text(verbatim: NativeLocalizedCount.isolated(count, locale: language.locale))
                                .monospacedDigit()
                        }
                        .accessibilityIdentifier("ecosystem-directory-count")
                        if inventory.folders.isEmpty && inventory.files.isEmpty {
                            Text(copy(.empty))
                        }
                    }
                    if !inventory.folders.isEmpty {
                        VEKAIDSection(copy(.folders)) {
                            ForEach(inventory.folders) { row in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(verbatim: row.name).font(.headline)
                                    Text(verbatim: row.description).foregroundStyle(.secondary)
                                    Text(verbatim: NativeEcosystemCatalog.referenceBranch(forFolder: row.name))
                                        .font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    if !inventory.files.isEmpty {
                        VEKAIDSection(copy(.documents)) {
                            ForEach(inventory.files) { row in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(verbatim: row.label).font(.headline)
                                    Text(verbatim: row.branch + " / " + row.path)
                                        .font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            } else if failed {
                Text(copy(.unavailable))
            } else {
                ProgressView()
            }
        }
        .navigationTitle(copy(directoryOnly ? .registry : .title))
        .searchable(text: $query, placement: directoryOnly ? .navigationBarDrawer(displayMode: .always) : .automatic,
                    prompt: Text(copy(.search)))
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
