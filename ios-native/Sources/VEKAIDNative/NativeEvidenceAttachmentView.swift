#if os(iOS) && canImport(CryptoKit) && canImport(PDFKit) && canImport(Vision)
import SwiftUI
import UniformTypeIdentifiers
import QuickLook
import PhotosUI
import CoreTransferable

struct NativeEvidenceAttachmentView: View {
    let evidence: NativeSkillEvidence
    let language: NativeShellLocale
    @State private var store: NativeEvidenceAttachmentStore?
    @State private var archive: NativeEvidenceAttachmentArchive?
    @State private var importing = false
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var importingArchive = false
    @State private var exporting = false
    @State private var busy = false
    @State private var exportDocument: AttachmentExportDocument?
    @State private var notice: String?
    @State private var selectedForRemoval: NativeEvidenceAttachment?
    @State private var preview: Preview?
    @State private var previewDirectory: URL?
    @State private var recognizedText: String?
    @State private var selection = NativeAttachmentSelection()
    @State private var importTask: Task<Void, Never>?
    @State private var requestID = UUID()
    @State private var recognitionTask: Task<Void, Never>?

    private struct Preview: Identifiable {
        let url: URL
        var id: URL { url }
    }

    private func tr(_ key: NativeAttachmentCopy.Key) -> String {
        NativeAttachmentCopy.text(key, language.identifier)
    }

    private func message(for error: Error) -> String {
        guard let failure = error as? NativeEvidenceAttachment.Failure else { return tr(.failed) }
        switch failure {
        case .empty: return tr(.empty)
        case .invalid: return tr(.unsupported)
        default: return tr(.failed)
        }
    }

    private func clearRecognition() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognizedText = nil
        selection.clear()
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr(.explanation)).font(.footnote).foregroundStyle(.secondary)
                Text(tr(.privacy)).font(.footnote).foregroundStyle(.secondary)
                if let archive {
                    Text("\(archive.items.count) / \(NativeEvidenceAttachmentArchive.maxCount)").font(.caption.monospacedDigit())
                    Button { importingArchive = false; importing = true } label: { Label(tr(.add), systemImage: "plus.circle") }
                        .disabled(busy || archive.items.count >= NativeEvidenceAttachmentArchive.maxCount)
                    PhotosPicker(selection: $pickedPhoto, matching: .images, preferredItemEncoding: .current) {
                        Label(tr(.addPhoto), systemImage: "photo.on.rectangle")
                    }
                    .disabled(busy || archive.items.count >= NativeEvidenceAttachmentArchive.maxCount)
                    Button { importingArchive = true; importing = true } label: { Label(tr(.importArchive), systemImage: "square.and.arrow.down") }
                        .disabled(busy)
                    Button(action: prepareExport) { Label(tr(.exportArchive), systemImage: "square.and.arrow.up") }
                        .disabled(busy || archive.items.isEmpty)
                } else {
                    Button { load() } label: { Label(NativeReleaseQualityCopy.text(.retry, language.identifier), systemImage: "arrow.clockwise") }
                        .disabled(busy)
                }
                if busy { ProgressView() }
                if let notice { Text(notice).font(.footnote).foregroundStyle(.secondary) }
            }
            if let archive {
                ForEach(archive.items) { item in
                    Section {
                        Label(item.name, systemImage: item.kind == .pdf || item.kind == .txt ? "doc.text" : "photo")
                            .font(.headline)
                        Text(ByteCountFormatter.string(fromByteCount: Int64(item.bytes.count), countStyle: .file))
                            .font(.caption).foregroundStyle(.secondary)
                        Label(tr(.integrity), systemImage: "checkmark.shield")
                            .font(.subheadline)
                        Text(verbatim: item.sha256).font(.caption.monospaced()).textSelection(.enabled)
                        Button { open(item) } label: { Label(tr(.open), systemImage: "doc.viewfinder") }
                            .disabled(busy)
                        Button { recognize(item) } label: { Label(tr(.ocr), systemImage: "text.viewfinder") }
                            .disabled(busy)
                        Button(role: .destructive) { selectedForRemoval = item } label: {
                            Label(tr(.remove), systemImage: "trash")
                        }.disabled(busy)
                    }
                }
            }
            if let recognizedText {
                Section {
                    Text(tr(.ocrLimit)).font(.footnote).foregroundStyle(.secondary)
                    Text(verbatim: recognizedText.isEmpty ? tr(.noText) : recognizedText).textSelection(.enabled)
                    if !recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        NavigationLink {
                            NativeEvidenceReviewView(evidence: evidence, language: language, suggestedText: recognizedText)
                        } label: {
                            Label(language.identifier == "fr" ? "Utiliser un extrait dans mon examen" : "Use an excerpt in my review", systemImage: "square.and.pencil")
                        }
                        Button(language.identifier == "fr" ? "Conserver une copie texte" : "Keep a text copy") {
                            saveExtract(recognizedText)
                        }.disabled(busy || (archive?.items.count ?? NativeEvidenceAttachmentArchive.maxCount) >= NativeEvidenceAttachmentArchive.maxCount)
                    }
                    Button(tr(.closeText)) { clearRecognition() }
                } header: { Text(tr(.ocr)) }
            }
        }
        .navigationTitle(tr(.title))
        .onDisappear {
            requestID = UUID()
            importTask?.cancel()
            importTask = nil
            clearRecognition()
            busy = false
            pickedPhoto = nil
        }
        .task { if archive == nil { load() } }
        .onChange(of: pickedPhoto) { value in
            if let value { receivePhoto(value) }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: importingArchive ? [.json] : [.pdf, .jpeg, .png, .heic, .heif, .plainText]) { result in
            guard case .success(let url) = result else { return }
            receive(url, isArchive: importingArchive)
        }
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: "vekaid-pieces-jointes") { result in
            exportDocument = nil
            if case .failure(let error) = result, (error as? CocoaError)?.code != .userCancelled { notice = tr(.failed) }
        }
        .confirmationDialog(tr(.confirmRemove), isPresented: Binding(get: { selectedForRemoval != nil },
            set: { if !$0 { selectedForRemoval = nil } }), titleVisibility: .visible, presenting: selectedForRemoval) { item in
            Button(tr(.remove), role: .destructive) { remove(item) }
        } message: { item in Text(verbatim: item.name) }
        .sheet(item: $preview, onDismiss: clearPreview) { item in
            NavigationStack {
                AttachmentQuickLook(url: item.url)
                    .navigationTitle(tr(.open))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(NativeReleaseCopy.text(.close, language: language)) { preview = nil }
                        }
                    }
            }
        }
    }

    private func load() {
        clearRecognition()
        // Clear only our abandoned preview files, never unrelated temporary content.
        let temp = FileManager.default.temporaryDirectory
        let old = Date().addingTimeInterval(-86_400)
        if let candidates = try? FileManager.default.contentsOfDirectory(at: temp, includingPropertiesForKeys: [.creationDateKey]) {
            for candidate in candidates where candidate.lastPathComponent.hasPrefix("vekaid-attachment-preview-") {
                if let created = try? candidate.resourceValues(forKeys: [.creationDateKey]).creationDate, created < old {
                    try? FileManager.default.removeItem(at: candidate)
                }
            }
        }
        do {
            let target = try NativeEvidenceAttachmentStore.appStore(evidenceID: evidence.id)
            guard try NativeEvidenceStore.appStore().load().contains(where: { $0.id == evidence.id })
            else { throw NativeEvidenceAttachment.Failure.unavailable }
            archive = try target.load()
            store = target
            notice = nil
        } catch { store = nil; archive = nil; notice = message(for: error) }
    }

    private func checkSpace(_ target: NativeEvidenceAttachmentStore) throws {
        guard try NativeEvidenceAttachmentStore.appStore(evidenceID: evidence.id).folder == target.folder,
              try NativeEvidenceStore.appStore().load().contains(where: { $0.id == evidence.id })
        else { throw NativeEvidenceAttachment.Failure.unavailable }
    }

    private func receive(_ url: URL, isArchive: Bool) {
        guard let store, let baseline = archive, !busy else { return }
        busy = true
        let request = UUID()
        requestID = request
        notice = nil
        let expectedID = evidence.id
        importTask = Task { @MainActor in
            defer { if requestID == request { busy = false; importTask = nil; recognitionTask = nil } }
            do {
                let incoming = try await Task.detached(priority: .userInitiated) { () throws -> NativeEvidenceAttachmentArchive in
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    if isArchive {
                        let data = try NativeEvidenceAttachmentStore.read(url, max: NativeEvidenceAttachmentArchive.maxArchiveBytes)
                        return try NativeEvidenceAttachmentArchive.decode(data, expectedID: expectedID)
                    }
                    let data = try NativeEvidenceAttachmentStore.read(url, max: NativeEvidenceAttachment.maxBytes)
                    return .init(evidenceID: expectedID, items: [try NativeEvidenceAttachment.make(bytes: data, name: url.lastPathComponent)])
                }.value
                guard requestID == request, !Task.isCancelled else { return }
                try checkSpace(store)
                let updated = try baseline.merging(incoming)
                if updated != baseline {
                    try store.save(updated, replacing: baseline)
                    clearRecognition()
                    archive = updated
                }
                notice = tr(updated == baseline ? .duplicate : .saved)
            } catch { if requestID == request && !Task.isCancelled { notice = message(for: error) } }
        }
    }

    private func receivePhoto(_ photo: PhotosPickerItem) {
        guard let store, let baseline = archive, !busy else { pickedPhoto = nil; return }
        busy = true
        let request = UUID()
        requestID = request
        notice = nil
        let expectedID = evidence.id
        importTask = Task { @MainActor in
            defer { if requestID == request { busy = false; pickedPhoto = nil; importTask = nil; recognitionTask = nil } }
            do {
                guard let photo = try await photo.loadTransferable(type: BoundedEvidencePhoto.self)
                else { throw NativeEvidenceAttachment.Failure.invalid }
                guard requestID == request, !Task.isCancelled else { return }
                try checkSpace(store)
                let incoming = NativeEvidenceAttachmentArchive(evidenceID: expectedID, items: [photo.item])
                let updated = try baseline.merging(incoming)
                if updated != baseline {
                    try store.save(updated, replacing: baseline)
                    clearRecognition()
                    archive = updated
                }
                notice = tr(updated == baseline ? .duplicate : .saved)
            } catch { if requestID == request && !Task.isCancelled { notice = message(for: error) } }
        }
    }

    private func remove(_ item: NativeEvidenceAttachment) {
        defer { selectedForRemoval = nil }
        guard let store, let baseline = archive else { return }
        do {
            try checkSpace(store)
            var next = baseline
            next.items.removeAll { $0.id == item.id }
            try store.save(next, replacing: baseline)
            clearRecognition()
            archive = next
            notice = nil
        } catch { notice = message(for: error) }
    }

    private func prepareExport() {
        guard let store, let archive else { return }
        do {
            try checkSpace(store)
            guard try store.load() == archive else { throw NativeEvidenceAttachment.Failure.conflict }
            exportDocument = AttachmentExportDocument(bytes: try archive.encoded())
            exporting = true
        } catch { notice = message(for: error) }
    }

    private func open(_ item: NativeEvidenceAttachment) {
        clearPreview()
        if let source = selection.sourceID, source != item.id { clearRecognition() }
        do {
            guard let store else { throw NativeEvidenceAttachment.Failure.unavailable }
            try checkSpace(store)
            try item.validate()
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("vekaid-attachment-preview-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            previewDirectory = folder
            let url = folder.appendingPathComponent("document." + item.kind.fileExtension)
            try item.bytes.write(to: url, options: [.atomic, .completeFileProtection])
            preview = Preview(url: url)
        } catch { clearPreview(); notice = message(for: error) }
    }

    private func clearPreview() {
        if let previewDirectory { try? FileManager.default.removeItem(at: previewDirectory) }
        previewDirectory = nil
    }

    private func saveExtract(_ text: String) {
        guard let store, let baseline = archive, !busy else { return }
        do {
            try checkSpace(store)
            let item = try NativeEvidenceAttachment.make(bytes: Data(text.utf8), name: "extraction.txt")
            guard item.kind == .txt else { throw NativeEvidenceAttachment.Failure.invalid }
            var next = baseline
            try next.add(item)
            if next != baseline { try store.save(next, replacing: baseline); archive = next }
            notice = tr(next == baseline ? .duplicate : .saved)
        } catch { notice = message(for: error) }
    }

    private func recognize(_ item: NativeEvidenceAttachment) {
        guard !busy, let store else { return }
        busy = true
        let request = UUID()
        requestID = request
        clearRecognition()
        notice = nil
        let ticket = selection.start(item.id)
        recognitionTask = Task { @MainActor in
            defer { if requestID == request { busy = false; importTask = nil; recognitionTask = nil } }
            do {
                let result = try await Task.detached(priority: .userInitiated) { try item.extractedText() }.value
                guard !Task.isCancelled else { return }
                let available = Set((archive?.items ?? []).map(\.id))
                guard selection.accepts(ticket, source: item.id, available: available) else { return }
                guard requestID == request, !Task.isCancelled else { return }
                try checkSpace(store)
                guard try store.load().items.contains(item) else { throw NativeEvidenceAttachment.Failure.unavailable }
                recognizedText = result
            } catch {
                guard !Task.isCancelled else { return }
                notice = message(for: error)
            }
        }
    }
}

// The system photo picker grants only the selected item. Read the file while its
// temporary transfer URL is valid, enforcing the same byte and media limits as Files.
private struct BoundedEvidencePhoto: Transferable, Sendable {
    let item: NativeEvidenceAttachment
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { received in
            let data = try NativeEvidenceAttachmentStore.read(received.file, max: NativeEvidenceAttachment.maxBytes)
            let item = try NativeEvidenceAttachment.make(bytes: data, name: received.file.lastPathComponent)
            guard item.kind != .pdf, item.kind != .txt else { throw NativeEvidenceAttachment.Failure.invalid }
            return Self(item: item)
        }
    }
}

private struct AttachmentExportDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents, data.count <= NativeEvidenceAttachmentArchive.maxArchiveBytes
        else { throw NativeEvidenceAttachment.Failure.limit }
        bytes = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: bytes) }
}

private struct AttachmentQuickLook: UIViewControllerRepresentable {
    let url: URL
    func makeCoordinator() -> Coordinator { Coordinator(url: url) }
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: QLPreviewController, context: Context) {}
    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem { url as NSURL }
    }
}
#endif
