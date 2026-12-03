import SwiftUI
import UniformTypeIdentifiers

struct NativeWorkspaceView: View {
    @State private var snapshot = NativeWorkspace.Snapshot()
    @State private var store: NativeWorkspaceStore?
    @State private var ready = false
    @State private var importing = false
    @State private var exporting = false
    @State private var exportDocument: WorkspaceExport?
    @State private var pending: NativeWorkspace.Merge?
    @State private var message: LocalizedStringKey?
    @State private var query = ""

    var body: some View {
        List {
            Section("Stockage local") {
                Text("Les données restent sur cet appareil. Pour les récupérer depuis le web, exportez le fichier Workspace JSON depuis VEKAID, puis choisissez-le ici.")
                    .foregroundStyle(.secondary)
                Button { importing = true } label: {
                    Label("Importer une sauvegarde Workspace", systemImage: "square.and.arrow.down")
                }
                .disabled(!ready)
                Button {
                    do {
                        guard let store else { return }
                        exportDocument = WorkspaceExport(payload: try NativeWorkspace.encode(store.load()))
                        exporting = true
                    } catch { message = "La sauvegarde n’a pas pu être préparée." }
                } label: {
                    Label("Exporter une sauvegarde Workspace", systemImage: "square.and.arrow.up")
                }
                .disabled(!ready)
                if let message { Text(message).font(.footnote).accessibilityAddTraits(.updatesFrequently) }
            }
            if ready {
                ForEach(NativeWorkspace.Group.allCases) { group in
                    Section {
                        NavigationLink {
                            edit(group, nil)
                        } label: {
                            Label("Ajouter une entrée", systemImage: "plus")
                        }
                        let entries = filtered(snapshot[group])
                        if entries.isEmpty {
                            Text(query.isEmpty ? "Aucune entrée enregistrée" : "Aucun résultat")
                                .foregroundStyle(.secondary)
                        }
                        ForEach(entries) { entry in
                            NavigationLink {
                                edit(group, entry)
                            } label: {
                                Text(entry.title).lineLimit(3)
                            }
                        }
                    } header: {
                        Text(groupTitle(group))
                    }
                }
            }
        }
        .navigationTitle("Workspace")
        .searchable(text: $query, prompt: Text("Rechercher dans les entrées"))
        .task {
            guard store == nil else { return }
            do {
                let storage = try NativeWorkspaceStore.defaultStore()
                snapshot = try storage.load()
                store = storage
                ready = true
            } catch {
                message = "Stockage indisponible. Aucun fichier existant n’a été modifié."
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                guard ready, let store else { return }
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let source = try NativeWorkspace.boundedRead(url)
                let imported = try NativeWorkspace.decode(source)
                snapshot = try store.load()
                let preview = try NativeWorkspace.merge(local: snapshot, incoming: imported)
                if preview.added == 0 {
                    message = "Aucun ajout. Les entrées locales et les conflits sont conservés sans changement."
                } else {
                    pending = preview
                }
            } catch {
                if (error as? CocoaError)?.code != .userCancelled {
                    message = "Import refusé : fichier illisible, trop volumineux ou incompatible. Aucune entrée modifiée."
                }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .json, defaultFilename: "vekaid-workspace") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: message = "Sauvegarde exportée."
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled {
                    message = "Échec de l’export. Le Workspace local reste intact."
                }
            }
        }
        .confirmationDialog("Confirmer l’importation", isPresented: Binding(
            get: { pending != nil },
            set: { if !$0 { pending = nil } }
        ), titleVisibility: .visible, presenting: pending) { preview in
            Button("Ajouter \(preview.added) entrées") { save(preview) }
            Button("Annuler", role: .cancel) { pending = nil }
        } message: { preview in
            Text("\(preview.unchanged) entrées identiques, \(preview.conflicts) conflits. Les données existantes ne seront pas écrasées.")
        }
    }

    private func edit(_ group: NativeWorkspace.Group, _ entry: NativeWorkspace.Entry?) -> some View {
        WorkspaceEntryEditor(section: groupTitle(group), entry: entry) { title, body in
            guard let store else { return false }
            do {
                let fresh = try store.load()
                snapshot = fresh
                let proposal = try NativeWorkspace.edited(fresh, group: group, replacing: entry,
                                                          title: title, body: body)
                try store.save(proposal)
                snapshot = proposal
                // An outstanding import preview can no longer be replayed over this edit.
                pending = nil
                return true
            } catch { return false }
        }
    }

    private func filtered(_ entries: [NativeWorkspace.Entry]) -> [NativeWorkspace.Entry] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return entries }
        return entries.filter {
            $0.title.localizedStandardContains(term) || $0.body.localizedStandardContains(term)
        }
    }
    private func groupTitle(_ group: NativeWorkspace.Group) -> LocalizedStringKey {
        switch group {
        case .notes: return "Second Brain"
        case .studio: return "Studio"
        case .audit: return "Journal de sécurité"
        }
    }
    private func save(_ preview: NativeWorkspace.Merge) {
        do {
            guard let store else { return }
            let latest = try store.load()
            guard latest == snapshot else {
                snapshot = latest
                message = "Le Workspace a changé depuis l’aperçu. Relancez l’import pour vérifier les nouveaux ajouts."
                pending = nil
                return
            }
            try store.save(preview.snapshot)
            snapshot = preview.snapshot
            message = "Import terminé : \(preview.added) nouvelles entrées. Aucun conflit écrasé."
        } catch {
            message = "Enregistrement impossible. Les entrées existantes sont conservées."
        }
        pending = nil
    }
}


private struct WorkspaceEntryEditor: View {
    @Environment(\.dismiss) private var dismiss
    let section: LocalizedStringKey
    let entry: NativeWorkspace.Entry?
    let save: (String, String) -> Bool
    @State private var title: String
    @State private var content: String
    @State private var failed = false

    init(section: LocalizedStringKey, entry: NativeWorkspace.Entry?, save: @escaping (String, String) -> Bool) {
        self.section = section
        self.entry = entry
        self.save = save
        _title = State(initialValue: entry?.title ?? "")
        _content = State(initialValue: entry?.body ?? "")
    }

    private var valid: Bool {
        (1...200).contains(title.trimmingCharacters(in: .whitespacesAndNewlines).utf16.count)
            && content.utf16.count <= 20_000
    }

    var body: some View {
        Form {
            Section(section) {
                TextField("Titre", text: $title)
                if let entry { Text(verbatim: entry.date).font(.footnote).foregroundStyle(.secondary) }
                TextEditor(text: $content).frame(minHeight: 180).accessibilityLabel("Contenu")
            }
            if failed {
                Text("Échec de l’enregistrement. L’entrée existante n’a pas été modifiée.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(entry == nil ? "Nouvelle entrée" : "Modifier l’entrée")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Enregistrer") {
                    if save(title, content) { dismiss() } else { failed = true }
                }.disabled(!valid || (entry?.title == title && entry?.body == content))
            }
        }
    }
}

private struct WorkspaceExport: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let payload: Data

    init(payload: Data) { self.payload = payload }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        _ = try NativeWorkspace.decode(data)
        payload = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: payload)
    }
}
