import SwiftUI
import UniformTypeIdentifiers

struct NativeWorkspaceView: View {
    let language: NativeShellLocale
    let notesOnly: Bool

    init(language: NativeShellLocale, notesOnly: Bool = false) {
        self.language = language
        self.notesOnly = notesOnly
    }
    private func tr(_ key: NativeWorkspaceCopy.Key) -> String {
        NativeWorkspaceCopy.text(key, language.identifier)
    }

    @State private var snapshot = NativeWorkspace.Snapshot()
    @State private var store: NativeWorkspaceStore?
    @State private var ready = false
    @State private var importing = false
    @State private var exporting = false
    @State private var exportDocument: WorkspaceExport?
    @State private var pending: NativeWorkspace.Merge?
    @State private var message: String?
    @State private var query = ""
    @State private var selectedGroup: NativeWorkspace.Group?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion

    private var visibleGroups: [NativeWorkspace.Group] {
        notesOnly ? [.notes] : (selectedGroup.map { [$0] } ?? NativeWorkspace.Group.allCases)
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            if !notesOnly {
                VEKAIDSection(tr(.local)) {
                    Text(tr(.migration))
                        .foregroundStyle(.secondary)
                    Button { importing = true } label: {
                        NativeEditorialFeature(title: tr(.importBackup), asset: "ApprovedSilver", icon: "square.and.arrow.down", height: 108)
                    }
                    .buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("native-workspace-import")
                    .disabled(!ready)
                    Button {
                        do {
                            guard let store else { return }
                            exportDocument = WorkspaceExport(payload: try NativeWorkspace.encode(store.load()))
                            exporting = true
                        } catch { message = tr(.exportError) }
                    } label: {
                        Label(tr(.exportBackup), systemImage: "square.and.arrow.up")
                    }
                    .disabled(!ready)
                    if ready, let message { Text(message).font(.footnote).accessibilityAddTraits(.updatesFrequently) }
                }
            }
            if !ready {
                Section {
                    if let message {
                        Text(message).foregroundStyle(.secondary).accessibilityAddTraits(.updatesFrequently)
                        Button(NativeReleaseQualityCopy.text(.retry, language.identifier)) { loadWorkspace() }
                            .accessibilityIdentifier("native-workspace-retry")
                    } else {
                        ProgressView(NativeCommerceCopy.text(.loading, language.identifier))
                            .accessibilityIdentifier("native-workspace-loading")
                    }
                }
            }
            if notesOnly {
                Section {
                    Label(tr(.local), systemImage: "internaldrive")
                        .foregroundStyle(.secondary)
                    if ready, let message { Text(message).font(.footnote).accessibilityAddTraits(.updatesFrequently) }
                }
            }
            if ready {
                if !notesOnly {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                Button { selectedGroup = nil } label: {
                                    NativeUXChip(title: NativeUXText.all(language.identifier), selected: selectedGroup == nil)
                                }.buttonStyle(NativeEditorialPressStyle())
                                ForEach(NativeWorkspace.Group.allCases) { group in
                                    Button {
                                        withAnimation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.86)) {
                                            selectedGroup = group
                                        }
                                    } label: {
                                        NativeUXChip(title: groupTitle(group), selected: selectedGroup == group)
                                    }.buttonStyle(NativeEditorialPressStyle())
                                }
                            }
                        }.accessibilityIdentifier("native-workspace-group-filter")
                    }
                }
                if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                   visibleGroups.allSatisfy({ filtered(snapshot[$0]).isEmpty }) {
                    Section {
                        Button(NativeReleaseQualityCopy.text(.clearFilters, language.identifier)) { query = "" }
                            .accessibilityIdentifier("native-workspace-clear-search")
                    }
                }
                ForEach(visibleGroups) { group in
                    Section {
                        NavigationLink {
                            edit(group, nil)
                        } label: {
                            Label(tr(.add), systemImage: "plus")
                        }
                        let entries = filtered(snapshot[group])
                        if entries.isEmpty {
                            Text(tr(query.isEmpty ? .empty : .noResults))
                                .foregroundStyle(.secondary)
                        }
                        ForEach(entries) { entry in
                            NavigationLink {
                                edit(group, entry)
                            } label: {
                                Label(entry.title, systemImage: group == .notes ? "note.text" : "doc.text")
                                    .font(.body.weight(.medium))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    } header: {
                        VEKAIDSectionLabel(groupTitle(group))
                    }
                }
            }

        }
        .navigationTitle(notesOnly ? "Second Brain" : "Workspace")
        .searchable(text: $query, prompt: Text(tr(.search)))
        .task { loadWorkspace() }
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
                    message = tr(.noChanges)
                } else {
                    pending = preview
                }
            } catch {
                if (error as? CocoaError)?.code != .userCancelled {
                    message = tr(.invalidImport)
                }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .json, defaultFilename: "vekaid-workspace") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: message = tr(.exportDone)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled {
                    message = tr(.exportFailed)
                }
            }
        }
        .confirmationDialog(tr(.importTitle), isPresented: Binding(
            get: { pending != nil },
            set: { if !$0 { pending = nil } }
        ), titleVisibility: .visible, presenting: pending) { preview in
            Button(tr(.importAction)) { save(preview) }
            Button(tr(.cancel), role: .cancel) { pending = nil }
        } message: { preview in
            Text(NativeWorkspaceCopy.counts(.counts, language.identifier, [preview.added, preview.unchanged, preview.conflicts]))
        }
    }

    private func loadWorkspace() {
        guard !ready, store == nil else { return }
        message = nil
        do {
            let storage = try NativeWorkspaceStore.defaultStore()
            snapshot = try storage.load()
            store = storage
            ready = true
        } catch {
            message = tr(.storageError)
        }
    }

    private func edit(_ group: NativeWorkspace.Group, _ entry: NativeWorkspace.Entry?) -> some View {
        WorkspaceEntryEditor(section: groupTitle(group), language: language, entry: entry,
                             remove: { expected in try remove(group, expected) }) { title, body in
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

    private func remove(_ group: NativeWorkspace.Group, _ expected: NativeWorkspace.Entry) throws {
        guard let store else { throw CocoaError(.fileWriteUnknown) }
        let fresh = try store.load()
        snapshot = fresh
        let updated = try NativeWorkspace.removing(fresh, group: group, expected: expected)
        try store.save(updated)
        snapshot = updated
        pending = nil
    }

    private func filtered(_ entries: [NativeWorkspace.Entry]) -> [NativeWorkspace.Entry] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return entries }
        return entries.filter {
            $0.title.localizedStandardContains(term) || $0.body.localizedStandardContains(term)
        }
    }
    private func groupTitle(_ group: NativeWorkspace.Group) -> String {
        switch group {
        case .notes: return "Second Brain"
        case .studio: return "Studio"
        case .audit: return NativeWorkspaceCopy.auditTitle(language.identifier)
        }
    }
    private func save(_ preview: NativeWorkspace.Merge) {
        do {
            guard let store else { return }
            let latest = try store.load()
            guard latest == snapshot else {
                snapshot = latest
                message = tr(.stale)
                pending = nil
                return
            }
            try store.save(preview.snapshot)
            snapshot = preview.snapshot
            message = NativeWorkspaceCopy.counts(.imported, language.identifier, [preview.added])
        } catch {
            message = tr(.saveError)
        }
        pending = nil
    }
}


private struct WorkspaceEntryEditor: View {
    @Environment(\.dismiss) private var dismiss
    let section: String
    let language: NativeShellLocale
    private func tr(_ key: NativeWorkspaceCopy.Key) -> String {
        NativeWorkspaceCopy.text(key, language.identifier)
    }
    let entry: NativeWorkspace.Entry?
    let remove: (NativeWorkspace.Entry) throws -> Void
    let save: (String, String) -> Bool
    @State private var confirmRemoval = false
    @State private var removalError: NativeWorkspaceCopy.Key?
    @State private var title: String
    @State private var content: String
    @State private var failed = false

    init(section: String, language: NativeShellLocale, entry: NativeWorkspace.Entry?,
         remove: @escaping (NativeWorkspace.Entry) throws -> Void, save: @escaping (String, String) -> Bool) {
        self.section = section
        self.language = language
        self.entry = entry
        self.remove = remove
        self.save = save
        _title = State(initialValue: entry?.title ?? "")
        _content = State(initialValue: entry?.body ?? "")
    }

    private var valid: Bool {
        (1...200).contains(title.trimmingCharacters(in: .whitespacesAndNewlines).utf16.count)
            && content.utf16.count <= 20_000
    }

    var body: some View {
        VEKAIDSignatureForm {
            VEKAIDSection(section) {
                NativeLabeledField(label: tr(.title), text: $title)
                if let entry { Text(verbatim: entry.date).font(.footnote).foregroundStyle(.secondary) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr(.body)).font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
                    TextEditor(text: $content).frame(minHeight: 180).accessibilityLabel(tr(.body))
                }
            }
            if let removalError {
                Text(tr(removalError))
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if failed {
                Text(tr(.entryError))
                    .foregroundStyle(.secondary)
            }
            if entry != nil {
                Button(tr(.deleteEntry), role: .destructive) { confirmRemoval = true }
                    .accessibilityIdentifier("native-workspace-delete")
            }
        }
        .alert(tr(.deleteQuestion), isPresented: $confirmRemoval) {
            Button(tr(.cancel), role: .cancel) {}
            Button(tr(.deleteEntry), role: .destructive) {
                guard let entry else { return }
                do {
                    try remove(entry)
                    dismiss()
                } catch NativeWorkspace.Rejection.changed {
                    removalError = .deleteChanged
                } catch {
                    removalError = .saveError
                }
            }
        } message: {
            if let entry { Text(verbatim: entry.title) }
        }
        .navigationTitle(tr(entry == nil ? .newEntry : .editEntry))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(tr(.save)) {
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

