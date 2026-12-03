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
                        let entries = filtered(snapshot[group])
                        if entries.isEmpty {
                            Text(query.isEmpty ? "Aucune entrée enregistrée" : "Aucun résultat")
                                .foregroundStyle(.secondary)
                        }
                        ForEach(entries) { entry in
                            NavigationLink {
                                ScrollView {
                                    VStack(alignment: .leading, spacing: 16) {
                                        Text(entry.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                                        Text(entry.date).font(.footnote).foregroundStyle(.secondary)
                                        Text(verbatim: entry.body).textSelection(.enabled)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                                }.navigationTitle(groupTitle(group))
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
