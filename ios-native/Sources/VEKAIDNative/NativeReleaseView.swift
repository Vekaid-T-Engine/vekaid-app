import SwiftUI
import UniformTypeIdentifiers

struct NativeReleaseView: View {
    let language: NativeShellLocale
    private func tr(_ key: NativeReleaseCopy.Key) -> String {
        NativeReleaseCopy.text(key, language: language)
    }
    @State private var store: NativeReleaseStore?
    @State private var records: [NativeReleaseEntry] = []
    private enum ImportSource { case web, native }
    @State private var importSource = ImportSource.web
    @State private var exporting = false
    @State private var exportDocument: ReleaseBackupDocument?
    @State private var choosing = false
    @State private var preview: NativeReleaseChecklist.Preview?
    @State private var reading = false
    @State private var notice: String?

    var body: some View {
        List {
            Section {
                Text(tr(.steps))
                Text(tr(.introduction))
                    .foregroundStyle(.secondary)
                Button(tr(.importWeb)) { choose(.web) }
                    .disabled(store == nil || reading)
                Button(backupCopy(.importFile)) { choose(.native) }
                    .disabled(store == nil || reading)
                    .accessibilityIdentifier("release-backup-import")
                Button(backupCopy(.export), action: prepareExport)
                    .disabled(store == nil || reading)
                    .accessibilityIdentifier("release-backup-export")
                if reading { ProgressView() }
                if let notice { Text(notice).foregroundStyle(.secondary) }
            }
            if store != nil {
                Section(tr(.checklist)) {
                    ForEach(NativeReleaseCheck.allCases) { check in
                        let copy = NativeReleaseCopy.check(check, language: language)
                        Toggle(isOn: status(check)) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(copy.title).font(.headline)
                                Text(copy.detail).font(.footnote).foregroundStyle(.secondary)
                            }
                        }.accessibilityIdentifier("release-check-\(check.rawValue)")
                    }
                }
            }
        }
        .navigationTitle("Release & Discover")
        .task {
            guard store == nil else { return }
            do {
                let storage = try NativeReleaseStore.appStore()
                records = try storage.load()
                store = storage
            } catch { failure() }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            notice = nil
            let baseline = records
            let source = importSource
            Task { @MainActor in
                defer { reading = false }
                do {
                    preview = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let data = try AcademyWebImport.readSelectedFile(url)
                        switch source {
                        case .web: return try NativeReleaseChecklist.plan(data, local: baseline)
                        case .native: return try NativeReleaseChecklist.planNative(data, local: baseline)
                        }
                    }.value
                } catch { failure() }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: "vekaid-release-checklist") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: notice = backupCopy(.exported)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { notice = backupCopy(.exportFailed) }
            }
        }
        .confirmationDialog(tr(.importPreview),
                            isPresented: Binding(get: { preview != nil }, set: { if !$0 { preview = nil } }),
                            titleVisibility: .visible, presenting: preview) { plan in
            if !plan.added.isEmpty {
                Button(tr(.addChecks)) { apply(plan) }
            }
            Button(tr(.close), role: .cancel) { preview = nil }
        } message: { plan in
            Text(NativeReleaseCopy.preview(added: plan.added.count, kept: plan.kept, language: language))
        }
    }

    private func backupCopy(_ key: NativeReleaseBackupCopy.Key) -> String {
        NativeReleaseBackupCopy.text(key, language)
    }

    private func choose(_ source: ImportSource) {
        importSource = source
        choosing = true
    }

    private func prepareExport() {
        guard let store else { return }
        do {
            let bytes = try NativeReleaseChecklist.encodeBackup(store.load())
            exportDocument = ReleaseBackupDocument(bytes: bytes)
            exporting = true
            notice = nil
        } catch { notice = backupCopy(.exportFailed) }
    }

    private func status(_ check: NativeReleaseCheck) -> Binding<Bool> {
        Binding(get: { records.first { $0.id == check }?.status == .done }, set: { value in
            guard let store else { return }
            do {
                let next = try NativeReleaseChecklist.set(check, done: value, entries: store.load())
                try store.save(next)
                records = next
                notice = nil
            } catch { failure() }
        })
    }

    private func apply(_ plan: NativeReleaseChecklist.Preview) {
        defer { preview = nil }
        guard let store else { return }
        do {
            let next = try plan.apply(to: store.load())
            try store.save(next)
            records = next
            notice = tr(.imported)
        } catch { failure() }
    }

    private func failure() {
        notice = tr(.failure)
    }
}

private struct ReleaseBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws { throw CocoaError(.fileReadNoPermission) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

struct NativeStudioView: View {
    let language: NativeShellLocale
    private func tr(_ key: NativeReleaseCopy.Key) -> String {
        NativeReleaseCopy.text(key, language: language)
    }
    private var routes: [(name: String, query: String, detail: String, icon: String)] {
        [
            ("Image Studio", "Image Studio", tr(.imageDetail), "photo"),
            ("AI Video Factory", "AI Video Factory", tr(.videoDetail), "film"),
            ("Shortform Studio", "Shortform Studio", tr(.shortformDetail), "rectangle.stack"),
            (tr(.voiceName), "voix", tr(.voiceDetail), "waveform")
        ]
    }
    var body: some View {
        List {
            Section(tr(.studioSection)) {
                ForEach(routes.indices, id: \.self) { index in
                    let route = routes[index]
                    NavigationLink {
                        NativeEcosystemView(language: language, initialQuery: route.query)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Label(route.name, systemImage: route.icon).font(.headline)
                            Text(route.detail).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section {
                NavigationLink { NativeReleaseView(language: language) } label: {
                    Label("Release & Discover", systemImage: "checklist")
                }
            }
        }
        .navigationTitle("Studio")
    }
}
