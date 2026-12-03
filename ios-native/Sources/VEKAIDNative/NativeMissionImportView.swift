import SwiftUI
import UniformTypeIdentifiers

struct NativeMissionImportView: View {
    let missions: [Mission]
    let language: NativeShellLocale
    let write: (NativeMissionWebImport.Preview) -> Bool
    @State private var choosing = false
    @State private var exporting = false
    @State private var exportDocument: MissionBackupDocument?

    @State private var reading = false
    @State private var preview: NativeMissionWebImport.Preview?
    @State private var notice: String?

    private var fr: Bool { language.identifier == "fr" }
    static func title(_ language: NativeShellLocale) -> String {
        language.identifier == "fr" ? "Importer les missions du Web" : "Import Web missions"
    }

    var body: some View {
        Form {
            Section {
                Text(fr
                     ? "Choisis une sauvegarde de missions iPhone, une sauvegarde VEKAID Web ou l’export JSON des missions Atlas. Seules les missions sont ajoutées, sans écraser celles déjà présentes."
                     : "Choose an iPhone mission backup, a VEKAID Web backup or a JSON export of Atlas missions. Only missions are added, without overwriting existing ones.")
                Button(fr ? "Choisir un fichier JSON" : "Choose a JSON file") { choosing = true }
                    .disabled(reading)
                if reading { ProgressView() }
            }
            Section(fr ? "Sauvegarde des missions sur cet iPhone" : "Back up missions from this iPhone") {
                Text(fr
                     ? "Cette sauvegarde JSON contient les titres et notes de missions. Choisis un emplacement privé. Elle ne contient aucun jeton ni profil."
                     : "This JSON backup includes mission titles and notes. Choose a private location. It contains no tokens or profiles.")
                    .foregroundStyle(.secondary)
                Button(fr ? "Exporter mes missions" : "Export my missions") {
                    do {
                        exportDocument = MissionBackupDocument(bytes: try NativeMissionBackup.encode(missions))
                        exporting = true
                    } catch {
                        notice = fr ? "La sauvegarde n’a pas pu être préparée." : "Could not prepare the backup."
                    }
                }
                .disabled(reading || missions.isEmpty)
                .accessibilityIdentifier("native-mission-export")
            }
            if let preview {
                Section(fr ? "Aperçu de l’import" : "Import preview") {
                    LabeledContent(fr ? "Missions à ajouter" : "Missions to add", value: preview.additions.count.formatted())
                    if preview.legacyAddedCount > 0 {
                        LabeledContent(fr ? "Dont missions héritées" : "Including legacy missions",
                                       value: preview.legacyAddedCount.formatted())
                    }
                    LabeledContent(fr ? "Déjà présentes, conservées" : "Existing missions kept", value: preview.keptCount.formatted())
                    ForEach(Array(preview.additions.prefix(5))) { item in
                        Text(verbatim: item.title).lineLimit(2)
                    }
                    Button(fr ? "Ajouter les missions" : "Add missions") {
                        if write(preview) {
                            notice = fr ? "Import terminé. Les missions existantes ont été conservées."
                                        : "Import complete. Existing missions were kept."
                        } else {
                            notice = fr ? "Import non effectué. Recharge le fichier pour préparer un nouvel aperçu."
                                        : "Nothing was imported. Select the file again to create a fresh preview."
                        }
                        self.preview = nil
                    }.disabled(preview.additions.isEmpty)
                    Button(fr ? "Annuler l’import" : "Cancel import", role: .cancel) { self.preview = nil }
                }
            }
            if let notice { Text(notice).foregroundStyle(.secondary) }
        }
        .navigationTitle(Self.title(language))
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: "VEKAID-missions") { result in
            defer { exportDocument = nil }
            switch result {
            case .success:
                notice = fr ? "Sauvegarde enregistrée." : "Backup saved."
            case .failure:
                notice = fr ? "Sauvegarde non enregistrée." : "Backup was not saved."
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
                    notice = fr ? "Fichier incompatible ou trop volumineux. Aucune mission modifiée."
                                : "Incompatible or oversized file. No missions were changed."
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
