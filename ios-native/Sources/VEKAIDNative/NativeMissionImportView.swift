import SwiftUI
import UniformTypeIdentifiers

struct NativeMissionImportView: View {
    let missions: [Mission]
    let language: NativeShellLocale
    let write: (NativeMissionWebImport.Preview) -> Bool
    @State private var secureBackup = false
    @State private var choosing = false
    @State private var exporting = false
    @State private var exportDocument: MissionBackupDocument?

    @State private var reading = false
    @State private var preview: NativeMissionWebImport.Preview?
    @State private var notice: String?
    @State private var account: NativeAccounts.Space?

    private var copy: NativeMissionBackupCopy { NativeMissionBackupCopy(language) }
    static func title(_ language: NativeShellLocale) -> String {
        NativeMissionBackupCopy(language).text(.title)
    }

    var body: some View {
        VEKAIDSignatureForm {
            Section {
                Text(copy.text(.importHint))
                Text(NativeCodeRuleBook.text("Depuis VEKAID Web, exporte tes missions au format JSON dans Fichiers. Sélectionne ce fichier ici, lis l’aperçu puis confirme uniquement les ajouts que tu souhaites. Ce transfert est manuel, pas une synchronisation.", "From VEKAID Web, export your missions as a JSON file in Files. Select that file here, review the preview and confirm only the additions you want. This is a manual transfer, not synchronization.", locale: language.identifier))
                    .font(.subheadline).foregroundStyle(.secondary)
                Button(copy.text(.choose)) { choosing = true }
                    .disabled(reading)
                    .accessibilityIdentifier("native-mission-select-backup")
                if reading { ProgressView() }
            }
            VEKAIDSection(copy.text(.backup)) {
                Text(copy.text(.backupHint))
                    .foregroundStyle(.secondary)
                Button(copy.text(.export)) {
                    do {
                        exportDocument = MissionBackupDocument(bytes: try NativeMissionBackup.encode(missions))
                        exporting = true
                    } catch {
                        notice = copy.text(.backupFailed)
                    }
                }
                .disabled(reading || missions.isEmpty)
                .accessibilityIdentifier("native-mission-export")
                Button(language.identifier == "fr" ? "Sauvegarde chiffrée des missions" : "Encrypted mission backup") {
                    notice = nil
                    secureBackup = true
                }
                .disabled(reading || exporting || preview != nil)
                .accessibilityIdentifier("native-mission-secure-backup")
            }
            if let preview {
                VEKAIDSection(copy.text(.preview)) {
                    LabeledContent(copy.text(.adding), value: copy.count(preview.additions.count))
                    if preview.legacyAddedCount > 0 {
                        LabeledContent(copy.text(.legacy),
                                       value: copy.count(preview.legacyAddedCount))
                    }
                    LabeledContent(copy.text(.kept), value: copy.count(preview.keptCount))
                    ForEach(Array(preview.additions.prefix(5))) { item in
                        Text(verbatim: item.title).lineLimit(2)
                    }
                    Button(copy.text(.add)) {
                        guard let expected = account, NativeAccounts.activeSpace() == expected else {
                            notice = copy.text(.stale)
                            self.preview = nil
                            return
                        }
                        if write(preview) {
                            notice = copy.text(.imported)
                        } else {
                            notice = copy.text(.stale)
                        }
                        self.preview = nil
                    }.disabled(preview.additions.isEmpty)
                    Button(copy.text(.cancel), role: .cancel) { self.preview = nil }
                }
            }
            if let notice { Text(notice).foregroundStyle(.secondary) }
        }
        .navigationTitle(Self.title(language))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if account == nil { account = NativeAccounts.activeSpace() } }
        .sheet(isPresented: $secureBackup) {
            NativeSecureBackupView<NativeMissionWebImport.Preview>(
                french: language.identifier == "fr", scope: .missions, canExport: !missions.isEmpty,
                encode: { try NativeMissionBackup.encode(missions) },
                decode: { [missions] in try NativeMissionBackup.plan($0, current: missions) }
            ) { plan in
                preview = plan
                secureBackup = false
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: "VEKAID-missions") { result in
            defer { exportDocument = nil }
            switch result {
            case .success:
                notice = copy.text(.saved)
            case .failure:
                notice = copy.text(.notSaved)
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            preview = nil
            notice = nil
            reading = true
            let baseline = missions
            Task { @MainActor in
                defer { reading = false }
                do {
                    preview = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let data = try AcademyWebImport.readSelectedFile(url)
                        return try NativeMissionBackup.readPlan(data, current: baseline)
                    }.value
                } catch {
                    notice = copy.text(.rejected)
                }
            }
        }
    }
}

private struct MissionBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents, bytes.count <= AcademyWebImport.maxBytes else {
            throw NativeMissionWebImport.Failure.size
        }
        self.bytes = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}
