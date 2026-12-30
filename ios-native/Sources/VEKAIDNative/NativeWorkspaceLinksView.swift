import SwiftUI
import Foundation

/// A local reference is scoped by group, ID and original creation date; a new note
/// with a reused ID is not silently treated as the previously selected record.
struct NativeWorkspaceNode: Codable, Hashable {
    let group: NativeWorkspace.Group
    let id: String
    let date: String

    init(_ group: NativeWorkspace.Group, _ entry: NativeWorkspace.Entry) {
        self.group = group; id = entry.id; date = entry.date
    }

    func resolve(in snapshot: NativeWorkspace.Snapshot) -> NativeWorkspace.Entry? {
        snapshot[group].first { $0.id == id && $0.date == date }
    }
}

struct NativeWorkspaceEdge: Codable, Equatable, Identifiable {
    let id: UUID
    let from: NativeWorkspaceNode
    let to: NativeWorkspaceNode
}

/// Link records survive while both endpoints remain active or restorable from the trash.
enum NativeWorkspaceLinkRules {
    static let baseKey = "vekaid.native.workspaceLinks.v1"
    static let maxLinks = 500
    static let maxBytes = 1_000_000

    static func decode(_ data: Data) -> [NativeWorkspaceEdge]? {
        if data.isEmpty { return [] }
        guard data.count <= maxBytes,
              let decoded = try? JSONDecoder().decode([NativeWorkspaceEdge].self, from: data),
              decoded.count <= maxLinks, Set(decoded.map(\.id)).count == decoded.count else { return nil }
        return decoded
    }

    static func encode(_ links: [NativeWorkspaceEdge]) -> Data? {
        guard links.count <= maxLinks,
              let encoded = try? JSONEncoder().encode(links), encoded.count <= maxBytes else { return nil }
        return encoded
    }

    static func reconcile(_ links: [NativeWorkspaceEdge], in snapshot: NativeWorkspace.Snapshot,
                          trash: [NativeWorkspace.TrashRecord] = []) -> [NativeWorkspaceEdge] {
        let available = Set(NativeWorkspace.Group.allCases.flatMap { group in
            snapshot[group].map { NativeWorkspaceNode(group, $0) }
        } + trash.map { NativeWorkspaceNode($0.group, $0.entry) })
        var seen = Set<Set<NativeWorkspaceNode>>()
        return links.filter { edge in
            guard edge.from != edge.to, available.contains(edge.from), available.contains(edge.to) else { return false }
            return seen.insert(Set([edge.from, edge.to])).inserted
        }
    }
}

struct NativeWorkspaceLinksView: View {
    let language: NativeShellLocale
    let group: NativeWorkspace.Group
    let entry: NativeWorkspace.Entry
    let missions: [Mission]
    let saveMission: ((Mission, Mission) -> Bool)?
    @State private var data = Data()
    @State private var loadedToken: NativeAccountLoadToken?
    @State private var originToken = NativeAccountLoadToken()
    @AppStorage(NativeAccounts.activeSpaceKey) private var activeSpace = ""
    @State private var snapshot: NativeWorkspace.Snapshot?
    @State private var query = ""
    @State private var filter: NativeWorkspace.Group = .notes
    @State private var notice = ""
    @State private var pendingRemove: UUID?
    private var source: NativeWorkspaceNode { .init(group, entry) }
    private var edges: [NativeWorkspaceEdge]? { NativeWorkspaceLinkRules.decode(data) }
    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private func groupTitle(_ group: NativeWorkspace.Group) -> String {
        switch group { case .notes: return "Second Brain"; case .studio: return "Studio"; case .audit: return tr("Audit", "Audit") }
    }
    private var adjacent: [NativeWorkspaceEdge] { (edges ?? []).filter { $0.from == source || $0.to == source } }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                if originToken.matchesCurrent() { Text(entry.title).font(.title2.bold()) }
                Text(tr("Relie des notes existantes pour retrouver le contexte d’une décision. Les liens sont locaux, bidirectionnels à la consultation et ne modifient pas le texte des notes.", "Link existing notes to recover decision context. Links are local, visible from either end, and do not alter note text.")).font(.footnote).foregroundStyle(.secondary)
                Button(tr("Actualiser les notes", "Refresh notes")) { reload() }
                if !notice.isEmpty { Text(notice).font(.footnote) }
            }
            if let snapshot, let loadedToken, loadedToken.matchesCurrent(),
               source.resolve(in: snapshot) != nil, edges != nil {
                Section(tr("Liens existants", "Existing links")) {
                    if adjacent.isEmpty { Text(tr("Aucun lien.", "No links.")).foregroundStyle(.secondary) }
                    ForEach(adjacent) { edge in
                        let other = edge.from == source ? edge.to : edge.from
                        VStack(alignment: .leading, spacing: 7) {
                            if let target = other.resolve(in: snapshot) {
                                NavigationLink {
                                    AnyView(NativeWorkspaceView(language: language, missions: missions, saveMission: saveMission, target: target, targetGroup: other.group))
                                } label: {
                                    NativeProductRoute(title: target.title, icon: "link", detail: groupTitle(other.group))
                                }
                            } else {
                                Text(tr("Note indisponible ou dans la corbeille.", "Note unavailable or in trash.")).foregroundStyle(.secondary)
                            }
                            Button(tr("Retirer le lien", "Remove link"), role: .destructive) { pendingRemove = edge.id }.buttonStyle(.borderless)
                        }
                    }
                }
                Section(tr("Ajouter une relation", "Add a relationship")) {
                    Picker(tr("Catégorie", "Category"), selection: $filter) {
                        ForEach(NativeWorkspace.Group.allCases) { group in Text(groupTitle(group)).tag(group) }
                    }
                    TextField(tr("Rechercher par titre", "Search by title"), text: $query)
                    let candidates = snapshot[filter].filter { candidate in
                        let node = NativeWorkspaceNode(filter, candidate)
                        return node != source && !adjacent.contains { $0.from == node || $0.to == node } &&
                            (query.isEmpty || candidate.title.localizedStandardContains(query))
                    }
                    ForEach(Array(candidates.prefix(50))) { candidate in
                        Button { add(NativeWorkspaceNode(filter, candidate)) } label: {
                            Label(candidate.title, systemImage: "plus.circle")
                        }
                    }
                    if candidates.count > 50 {
                        Text(tr("Affinez la recherche pour afficher d’autres notes.", "Refine search to display more notes.")).font(.caption)
                    }
                    if candidates.isEmpty { Text(tr("Aucune autre note correspondante.", "No other matching note.")).foregroundStyle(.secondary) }
                }
            } else {
                Text(tr("Notes ou liens indisponibles. Aucune écriture effectuée.", "Notes or links unavailable. Nothing was written.")).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(tr("Relations", "Relationships"))
        .onAppear { reload() }
        .onChange(of: activeSpace) { _ in reload() }
        .confirmationDialog(tr("Retirer cette relation ?", "Remove this relationship?"), isPresented: Binding(get: { pendingRemove != nil }, set: { if !$0 { pendingRemove = nil } }), titleVisibility: .visible) {
            Button(tr("Retirer", "Remove"), role: .destructive) { if let id = pendingRemove { remove(id) }; pendingRemove = nil }
            Button(tr("Annuler", "Cancel"), role: .cancel) { pendingRemove = nil }
        }
    }
    private func reload() {
        let token = NativeAccountLoadToken()
        guard token == originToken else {
            snapshot = nil; data = Data(); loadedToken = nil; pendingRemove = nil; query = ""
            notice = tr("Espace modifié.", "Account space changed.")
            return
        }
        do {
            let store = try NativeWorkspaceStore.defaultStore()
            let snapshot = try store.load()
            let trash = try store.trash(in: snapshot)
            guard token.matchesCurrent() else { return }
            let key = token.space.key(NativeWorkspaceLinkRules.baseKey)
            let defaults = UserDefaults.standard
            let raw = defaults.object(forKey: key)
            guard raw == nil || raw is Data else {
                self.snapshot = nil; data = Data(); loadedToken = nil
                notice = tr("Liens indisponibles. Aucune écriture effectuée.", "Links unavailable. Nothing was written.")
                return
            }
            let stored = (raw as? Data) ?? Data()
            guard let decoded = NativeWorkspaceLinkRules.decode(stored) else {
                self.snapshot = nil
                data = Data()
                loadedToken = nil
                notice = tr("Liens indisponibles. Aucune écriture effectuée.", "Links unavailable. Nothing was written.")
                return
            }
            let reconciled = NativeWorkspaceLinkRules.reconcile(decoded, in: snapshot, trash: trash)
            var current = stored
            if reconciled != decoded {
                guard let encoded = NativeWorkspaceLinkRules.encode(reconciled) else {
                    self.snapshot = nil
                    data = Data()
                    loadedToken = nil
                    notice = tr("Enregistrement impossible.", "Unable to save.")
                    return
                }
                UserDefaults.standard.set(encoded, forKey: key)
                current = encoded
            }
            self.snapshot = snapshot
            data = current
            loadedToken = token
            notice = ""
        } catch {
            snapshot = nil
            data = Data()
            loadedToken = nil
            notice = tr("Impossible de charger les notes.", "Unable to load notes.")
        }
    }
    private func add(_ target: NativeWorkspaceNode) {
        reload()
        guard let snapshot, source.resolve(in: snapshot) != nil, target.resolve(in: snapshot) != nil,
              source != target, var links = edges, links.count < NativeWorkspaceLinkRules.maxLinks,
              !links.contains(where: { ($0.from == source && $0.to == target) || ($0.to == source && $0.from == target) }) else {
            notice = tr("Relation déjà présente, indisponible ou limite atteinte.", "Relationship already exists, unavailable, or limit reached."); return
        }
        links.append(.init(id: UUID(), from: source, to: target))
        persist(links)
    }
    private func remove(_ id: UUID) {
        guard originToken.matchesCurrent() else { return }
        reload()
        guard let links = edges else { return }
        persist(links.filter { $0.id != id })
    }
    private func persist(_ links: [NativeWorkspaceEdge]) {
        guard let token = loadedToken, token.matchesCurrent(),
              let encoded = NativeWorkspaceLinkRules.encode(links) else {
            notice = tr("Enregistrement impossible.", "Unable to save."); return
        }
        UserDefaults.standard.set(encoded, forKey: token.space.key(NativeWorkspaceLinkRules.baseKey))
        data = encoded
        notice = tr("Relations enregistrées.", "Relationships saved.")
    }
}
