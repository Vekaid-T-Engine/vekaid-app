import SwiftUI

/// The four Studio kinds. In the commercial app each one is the user's own projects of that kind
/// (missions created from the card), stored with the rest of the user's missions in their space.
/// Nothing here reads the owner's catalogue, a network service or another user's data.
enum NativeStudioKind: String, CaseIterable, Identifiable, Sendable {
    case image, video, shortform, voice
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .image: "photo"
        case .video: "film"
        case .shortform: "rectangle.stack"
        case .voice: "waveform"
        }
    }

    /// Same names as the original cards; the voice name is localized.
    func name(_ language: NativeShellLocale) -> String {
        switch self {
        case .image: "Image Studio"
        case .video: "AI Video Factory"
        case .shortform: "Shortform Studio"
        case .voice: NativeReleaseCopy.text(.voiceName, language: language)
        }
    }

    func detail(_ language: NativeShellLocale) -> String {
        switch self {
        case .image: NativeReleaseCopy.text(.imageDetail, language: language)
        case .video: NativeReleaseCopy.text(.videoDetail, language: language)
        case .shortform: NativeReleaseCopy.text(.shortformDetail, language: language)
        case .voice: NativeReleaseCopy.text(.voiceDetail, language: language)
        }
    }

    func workflow(_ language: NativeShellLocale) -> [String] {
        let fr = language.identifier == "fr"
        switch self {
        case .image: return fr ? ["Décris l’image, son public, son format et ses contraintes.", "Importe une image dans les outils de création, recadre-la et ajuste son rendu.", "Note le chemin du fichier, vérifie les droits et conserve la preuve."] : ["Describe the image, audience, format and constraints.", "Import an image into the creation tools, crop it and adjust its look.", "Record its file path, check rights and keep evidence."]
        case .video: return fr ? ["Écris un scénario court et découpe-le en plans.", "Crée tes plans puis assemble et découpe tes clips directement dans Studio.", "Vérifie son, sous-titres, droits et export final."] : ["Write a short script and split it into shots.", "Create your shots, then assemble and trim clips directly in Studio.", "Check sound, captions, rights and final export."]
        case .shortform: return fr ? ["Définis le sujet, l’accroche et une durée cible.", "Prépare le montage vertical, les sous-titres et l’appel à l’action.", "Vérifie la lisibilité et le rendu sur téléphone avant publication."] : ["Choose a topic, hook and target duration.", "Prepare vertical editing, captions and call to action.", "Check readability and phone playback before publishing."]
        case .voice: return fr ? ["Écris le texte et précise le ton, la langue et la durée.", "Enregistre ta voix ou crée une narration locale, puis découpe l’audio dans Studio.", "Nettoie et écoute le fichier final; conserve les autorisations."] : ["Write the script and specify tone, language and duration.", "Record your voice or generate local narration, then trim the audio in Studio.", "Clean and listen to the result; retain permissions."]
        }
    }

    /// The user's missions of this kind, in their stored order.
    func missions(in all: [Mission]) -> [Mission] {
        all.filter { $0.studio == rawValue }
    }
}

/// Access to the user's missions, owned by RootView: the single reader and writer of the store,
/// so a Studio addition can never be overwritten by a stale copy.
struct NativeStudioMissions {
    let missions: [Mission]
    let available: Bool
    var update: ((Mission, Mission) -> Bool)? = nil
    let add: (Mission) -> Bool
}

/// One Studio kind for the user: their projects of this kind and a way to start a new one.
struct NativeClientStudioView: View {
    let kind: NativeStudioKind
    let language: NativeShellLocale
    let store: NativeStudioMissions
    @State private var draftID = UUID()

    var body: some View {
        let mine = kind.missions(in: store.missions)
        VEKAIDSignatureList(editorial: true) {
            Section {
                NativeEditorialPhoto(asset: kind == .image ? "ApprovedSilver" : kind == .video ? "ApprovedKeyboard" : kind == .shortform ? "ApprovedStudent" : "ApprovedMetal", height: 148)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: kind.icon).font(.largeTitle.weight(.light))
                        .accessibilityHidden(true)
                    Text(kind.name(language)).font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text(kind.detail(language)).foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
                NavigationLink {
                    NativeStudioToolkit(kind: kind, language: language)
                } label: {
                    Label(language.identifier == "fr" ? "Ouvrir les outils de création" : "Open creation tools", systemImage: kind.icon)
                        .font(.headline)
                }
                DisclosureGroup(language.identifier == "fr" ? "Comment utiliser ce Studio" : "How to use this Studio") {
                    Text(language.identifier == "fr" ? "Les outils intégrés permettent de travailler sur tes fichiers et textes. Les missions servent à suivre les étapes; les générations IA distantes ne sont pas activées." : "Built-in tools work with your own files and text. Missions track progress; remote AI generation is not enabled.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    ForEach(Array(kind.workflow(language).enumerated()), id: \.offset) { step in
                        Text("\(step.offset + 1). \(step.element)").font(.subheadline)
                    }
                    Text(language.identifier == "fr" ? "Ouvre les outils de création pour produire un fichier. Nouvelle mission sert uniquement à suivre ton projet." : "Open creation tools to produce a file. New mission is only for tracking your project.").font(.footnote)
                }
                .accessibilityIdentifier("native-studio-guide-\(kind.rawValue)")
                NavigationLink {
                    NativeMissionEditor(mission: Mission(id: draftID, title: "", studio: kind.rawValue),
                                        language: language, creating: true) { draft in
                        var tagged = draft
                        tagged.studio = kind.rawValue
                        guard store.add(tagged) else { return false }
                        draftID = UUID()
                        return true
                    }
                } label: {
                    Label(language.text(.newMission), systemImage: "square.and.pencil")
                        .font(.headline)
                }
                .disabled(!store.available || store.missions.count >= NativeMissionChanges.maxCount)
                .accessibilityIdentifier("native-studio-new-\(kind.rawValue)")
                if store.missions.count >= NativeMissionChanges.maxCount {
                    Text(language.text(.missionLimit)).foregroundStyle(.secondary)
                }
            }
            Section(language.text(.missions)) {
                if mine.isEmpty {
                    Text(language.text(.noMissions))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("native-studio-empty-\(kind.rawValue)")
                }
                ForEach(mine) { mission in
                    NavigationLink {
                        NativeMissionEditor(mission: mission, language: language) { changed in
                            store.update?(mission, changed) ?? false
                        }
                    } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(mission.title, systemImage: mission.completed ? "checkmark.circle.fill" : "circle")
                        if let preview = mission.workPreview {
                            Text(preview).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native-studio-mission")
                    }.disabled(store.update == nil)
                }
            }
        }
        .navigationTitle(kind.name(language))
    }
}



#if os(iOS)
import AVFoundation
import AVKit
import PhotosUI
import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import UniformTypeIdentifiers
import UIKit
import Speech
#if canImport(FoundationModels)
import FoundationModels
#endif

// The project contains the working pixels, never the source file's location or EXIF.
private struct StudioImageDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data] }
    let header: Data
    let pixels: CGImage

    init(header: Data, pixels: CGImage) {
        self.header = header
        self.pixels = pixels
    }

    // Reading goes through the bounded importer before editor state is replaced.
    init(configuration: ReadConfiguration) throws { throw CocoaError(.fileReadUnsupportedScheme) }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let png = NSMutableData()
        guard let writer = CGImageDestinationCreateWithData(png as CFMutableData, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(writer, pixels, nil)
        guard CGImageDestinationFinalize(writer), header.count <= 16_384,
              png.length > 0, png.length <= 64 * 1024 * 1024 else { throw CocoaError(.fileWriteUnknown) }
        var result = header
        result.append(10)
        result.append(png as Data)
        return FileWrapper(regularFileWithContents: result)
    }
}

/// Local creation: each tool has its own controls, input and tangible result. No account or paid API.
private struct NativeStudioToolkit: View {
    let kind: NativeStudioKind
    let language: NativeShellLocale
    @State private var picking = false
    @State private var source: URL?
    @State private var output: URL?
    @State private var image: UIImage?
    private static let imageContext = CIContext()
    @State private var saturation = 1.0
    @State private var brightness = 0.0
    @State private var contrast = 1.0
    @State private var cropRatio = "original"
    @State private var cropPosition = 0.5
    @State private var imageExportInfo = ""
    @State private var quarterTurns = 0
    @State private var showOriginal = false
    @State private var imageFormat = "jpg"
    @State private var jpegQuality = 0.92
    @State private var script = ""
    @State private var scriptOwner = NativeAccountLoadToken()
    @State private var scriptBaseline = ""
    @State private var scriptConflict = false
    @State private var pendingText: String?
    private var scriptInput: Binding<String> {
        Binding(get: { script }, set: { value in
            guard value.count <= 20_000 else {
                error = t("Limite de 20 000 caractères. Le texte précédent est conservé.", "20,000 character limit. Previous text retained.")
                return
            }
            script = value
        })
    }

    private func loadScriptDraft() {
        guard scriptOwner.matchesCurrent() else { return }
        scriptBaseline = kind == .shortform ? shortDraft : voiceDraft
        script = scriptBaseline
        scriptConflict = false
    }

    @ViewBuilder private var textImportPreview: some View {
        if let pendingText {
            Text(t("Aperçu avant import", "Preview before import")).font(.headline)
            Text(pendingText).lineLimit(5).privacySensitive()
            let combined = script.isEmpty ? pendingText : script + "\n\n" + pendingText
            Button(t("Ajouter au scénario", "Append to script")) {
                guard scriptOwner.matchesCurrent(), !scriptConflict, combined.count <= 20_000 else { return }
                script = combined
                self.pendingText = nil
            }.disabled(combined.count > 20_000 || scriptConflict)
            if combined.count > 20_000 {
                Text(t("L’ensemble dépasserait 20 000 caractères.", "Combined text would exceed 20,000 characters.")).font(.footnote)
            }
            if !script.isEmpty {
                Button(t("Remplacer le scénario par ce texte", "Replace script with this text"), role: .destructive) {
                    guard scriptOwner.matchesCurrent(), !scriptConflict else { return }
                    script = pendingText
                    self.pendingText = nil
                }.disabled(scriptConflict)
            }
            Button(t("Annuler l’import", "Cancel import"), role: .cancel) { self.pendingText = nil }
        }
    }
    @AppStorage(NativeAccounts.storageKey("vekaid.native.studio.shortDraft.v1")) private var shortDraft = ""
    @AppStorage(NativeAccounts.storageKey("vekaid.native.studio.voiceDraft.v1")) private var voiceDraft = ""
    @AppStorage(NativeAccounts.storageKey(StudioNarrationSettings.key)) private var settingsData = Data()
    @State private var restoredDraft = false
    @AppStorage(NativeAccounts.storageKey("vekaid.native.studio.suggestion.v1")) private var generatedDraft = ""
    @State private var generatingDraft = false
    @State private var draftGenerationToken = UUID()
    @State private var draftGenerationTask: Task<Void, Never>?
    @State private var captions: [NativeStudioCaption] = []
    @State private var captionText = ""
    @State private var captionStart = 0.0
    @State private var captionEnd = 0.0
    @State private var editingCaptionID: UUID?
    @State private var captionScopeIsClip = false
    @State private var videoExportSession: AVAssetExportSession?
    @State private var videoExportToken = UUID()
    @State private var pickedMovie: PhotosPickerItem?
    @State private var movieImport: Task<Void, Never>?
    @State private var movieImportID = UUID()

    private func cancelMovieImport() {
        movieImportID = UUID()
        movieImport?.cancel()
        movieImport = nil
        pickedMovie = nil
    }

    @MainActor private func prepareMovie(photo: PhotosPickerItem? = nil, sourceFile: URL? = nil) {
        guard movieImport == nil, !exporting, isVisible, scriptOwner.matchesCurrent() else { return }
        let ticket = UUID()
        movieImportID = ticket
        error = nil
        movieImport = Task { @MainActor in
            var candidate: URL? = nil
            defer {
                if let candidate { try? FileManager.default.removeItem(at: candidate) }
                if movieImportID == ticket { movieImport = nil; pickedMovie = nil }
            }
            do {
                if let photo {
                    let transferred = try await photo.loadTransferable(type: AssemblyPhotoMovie.self)
                    candidate = transferred?.url
                } else if let sourceFile {
                    let copy = Task.detached(priority: .userInitiated) {
                        let access = sourceFile.startAccessingSecurityScopedResource()
                        defer { if access { sourceFile.stopAccessingSecurityScopedResource() } }
                        return try AssemblyPhotoMovie.protectedCopy(of: sourceFile)
                    }
                    let imported = try await withTaskCancellationHandler(operation: {
                        try await copy.value
                    }, onCancel: { copy.cancel() })
                    candidate = imported.url
                }
                try Task.checkCancellation()
                guard let url = candidate else { throw CocoaError(.fileReadCorruptFile) }
                let asset = AVURLAsset(url: url)
                let length = try await asset.load(.duration)
                let tracks = try await asset.loadTracks(withMediaType: .video)
                let playable = try await asset.load(.isPlayable)
                guard length.seconds.isFinite, length.seconds > 0, !tracks.isEmpty, playable else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                guard movieImportID == ticket, !Task.isCancelled, isVisible,
                      scriptOwner.matchesCurrent(), !exporting else { return }
                player?.pause()
                source = url
                candidate = nil
                output = nil
                captions = []
                captionScopeIsClip = false
                resetCaptionEditor()
                duration = length.seconds
                start = 0
                end = length.seconds
                captionEnd = min(duration, 2)
                player = AVPlayer(playerItem: AVPlayerItem(asset: asset))
            } catch {
                guard movieImportID == ticket, !Task.isCancelled, scriptOwner.matchesCurrent() else { return }
                self.error = t("Vidéo non chargée. Vérifie le format, la disponibilité iCloud et la limite de 200 Mo. Le montage précédent est conservé.", "Video not loaded. Check the format, iCloud availability and 200 MB limit. Previous edits were kept.")
            }
        }
    }
    @State private var recorder: AVAudioRecorder?
    @State private var recording = false
    @State private var recordingPermissionToken = UUID()
    @State private var requestingRecordingPermission = false
    @State private var isVisible = false
    @State private var speechRecognizer: SFSpeechRecognizer?
    @State private var recognition: SFSpeechRecognitionTask?
    @State private var recognizing = false
    @State private var recognitionToken = UUID()
    @State private var recognitionLanguage = ""
    @State private var transcriptPreview = ""
    @State private var transcriptAccount: NativeAccountLoadToken?
    @State private var transcriptSource: URL?
    @Environment(\.scenePhase) private var scenePhase
    @State private var player: AVPlayer?
    @State private var audioClipOutput: URL?
    @State private var audioExportSession: AVAssetExportSession?
    @State private var audioExportToken = UUID()
    @State private var audioLoadToken = UUID()
    @State private var audioEnvelope: [Double] = []
    @State private var envelopeTask: Task<[Double], Never>?
    @State private var envelopeToken = UUID()
    @State private var envelopeUnavailable = false
    @State private var duration = 0.0
    @State private var start = 0.0
    @State private var end = 0.0
    @State private var voiceID = ""
    @State private var rate = Double(AVSpeechUtteranceDefaultSpeechRate)
    @State private var speech = AVSpeechSynthesizer()
    @State private var voiceWriter = NativeStudioVoiceWriter()
    @State private var voiceExportToken = UUID()
    @State private var narrationOutput: URL?
    @State private var writingNarration = false
    @State private var exporting = false
    @State private var error: String?
    @ScaledMetric(relativeTo: .title) private var prompterSize: CGFloat = 36
    @State private var teleprompter = false
    private var fr: Bool { language.identifier == "fr" }
    private func t(_ f: String, _ e: String) -> String { fr ? f : e }
    @State private var narrationLocale = ""
    @State private var pitch = 1.0

    private var currentSettings: StudioNarrationSettings {
        StudioNarrationSettings(locale: narrationLocale, voice: voiceID, pitch: pitch, rate: rate)
    }

    private var recognitionLocales: [String] {
        Array(Set(SFSpeechRecognizer.supportedLocales().map(\.identifier))).sorted()
    }

    private var resolvedRecognitionLocale: String? {
        let locales = recognitionLocales
        if !recognitionLanguage.isEmpty {
            return locales.contains(recognitionLanguage) ? recognitionLanguage : nil
        }
        let target = Locale(identifier: language.identifier)
        if let exact = locales.first(where: { Locale(identifier: $0).identifier == target.identifier }) { return exact }
        guard let code = target.languageCode else { return nil }
        return locales.first(where: { Locale(identifier: $0).languageCode == code })
    }

    private var voiceLocales: [String] {
        Array(Set(AVSpeechSynthesisVoice.speechVoices().map(\.language))).sorted()
    }

    private var voices: [AVSpeechSynthesisVoice] {
        let target = narrationLocale.isEmpty ? language.identifier : narrationLocale
        return AVSpeechSynthesisVoice.speechVoices().filter { voice in
            if !narrationLocale.isEmpty { return voice.language == target }
            return NativeBriefingSpeech.voiceIndex(language: target, candidates: [voice.language]) != nil
        }.sorted { lhs, rhs in
            if lhs.quality != rhs.quality { return lhs.quality.rawValue > rhs.quality.rawValue }
            return lhs.identifier < rhs.identifier
        }
    }

    private func voiceQuality(_ voice: AVSpeechSynthesisVoice) -> String {
        switch voice.quality {
        case .premium: return t("Premium", "Premium")
        case .enhanced: return t("Améliorée", "Enhanced")
        default: return t("Standard", "Standard")
        }
    }

    private func narration(text: String? = nil) -> AVSpeechUtterance? {
        let available = voices
        guard let voice = available.first(where: { $0.identifier == voiceID }) ?? available.first else { return nil }
        let utterance = AVSpeechUtterance(string: text ?? script)
        utterance.voice = voice
        utterance.rate = Float(rate)
        utterance.pitchMultiplier = Float(pitch)
        return utterance
    }

    private var narrationControls: some View {
        Group {
            Picker(t("Langue de narration", "Narration language"), selection: Binding(
                get: { narrationLocale },
                set: { locale in
                    speech.stopSpeaking(at: .immediate)
                    voiceID = ""
                    narrationLocale = locale
                }
            )) {
                Text(t("Langue de l’application", "App language")).tag("")
                ForEach(voiceLocales, id: \.self) { code in
                    Text(language.locale.localizedString(forIdentifier: code) ?? code).tag(code)
                }
            }
            if voices.isEmpty {
                Text(t("Choisis une langue disposant d’une voix installée.", "Choose a language with an installed voice."))
            }
            Picker(t("Voix", "Voice"), selection: $voiceID) {
                Text(t("Automatique", "Automatic")).tag("")
                ForEach(voices, id: \.identifier) { voice in
                    Text(voice.name + " · " + voice.language + " · " + voiceQuality(voice)).tag(voice.identifier)
                }
            }
            if let selected = voices.first(where: { $0.identifier == voiceID }) ?? voices.first {
                Text(t("Voix utilisée", "Selected voice") + ": " + selected.name + " · " + voiceQuality(selected))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text(t("Vitesse", "Speed"))
            Slider(value: $rate, in: 0.35...0.6, step: 0.01)
            Text(t("Hauteur de voix", "Pitch"))
            Slider(value: $pitch, in: 0.8...1.2, step: 0.05)
            Button(t("Réinitialiser la voix", "Reset voice")) {
                speech.stopSpeaking(at: .immediate)
                narrationLocale = ""
                voiceID = ""
                rate = Double(AVSpeechUtteranceDefaultSpeechRate)
                pitch = 1
            }
        }.disabled(recording || recognizing || exporting)
    }
    private var imageRevision: String {
        "\(saturation)|\(brightness)|\(contrast)|\(cropRatio)|\(cropPosition)|\(quarterTurns)|\(imageFormat)|\(jpegQuality)"
    }
    private var allowed: [UTType] {
        switch kind { case .image: return [.image]; case .video: return [.movie]; case .voice: return [.audio]; case .shortform: return [.plainText] }
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(kind.name(language)).font(.title2.bold())
                switch kind {
                case .image: imageTool
                case .video: videoTool
                case .shortform: shortformTool
                case .voice: voiceTool
                }
            }
            if scriptConflict && scriptOwner.matchesCurrent() {
                Section {
                    Text(t("Sauvegarde suspendue. Partage ton texte avant de recharger la version enregistrée.", "Saving paused. Share your text before reloading the saved version."))
                    ShareLink(item: script) { Text(t("Partager mon texte", "Share my text")) }
                    Button(t("Recharger la version enregistrée", "Reload saved version"), action: loadScriptDraft)
                }
            }
            if let output {
                Section(t("Résultat", "Output")) {
                    ShareLink(item: output) { Label(t("Exporter le fichier", "Export file"), systemImage: "square.and.arrow.up") }
                    if kind == .image && !imageExportInfo.isEmpty {
                        Text(imageExportInfo).font(.subheadline.monospacedDigit())
                    }
                    Text(t("Fichier temporaire. Choisis Exporter le fichier puis Enregistrer dans Fichiers pour le conserver.", "Temporary file. Choose Export file, then Save to Files to keep a copy."))
                        .font(.footnote).foregroundStyle(.secondary)
                    Text(output.lastPathComponent).font(.footnote)
                }
            }
            if exporting { ProgressView() }
            if let error { Text(error).foregroundStyle(.secondary) }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if kind == .image, let image { imagePreview(image) }
        }
        .navigationTitle(kind.name(language))
        .fileImporter(isPresented: $picking, allowedContentTypes: allowed) { result in
            do { try importFile(result.get()) }
            catch { self.error = error.localizedDescription }
        }
        .fileExporter(isPresented: $writingImageProject, document: imageDocument,
                      contentType: .data, defaultFilename: "VEKAID-Image.vekaidimage") { result in
            imageDocument = nil
            if case .failure(let failure) = result { error = failure.localizedDescription }
        }
        .onChange(of: writingImageProject) { presented in
            if !presented { imageDocument = nil }
        }
        .fileImporter(isPresented: $pickingImageProject, allowedContentTypes: [.data]) { result in
            do { try openImageProject(result.get()) }
            catch {
                if (error as NSError).code != NSUserCancelledError {
                    self.error = t("Projet non lisible. La photo actuelle est conservée.", "Cannot read project. Current photo retained.")
                }
            }
        }
        .sheet(isPresented: $teleprompter) {
            NavigationStack {
                ScrollView { Text(script).font(.system(size: prompterSize, weight: .medium)).padding(24).frame(maxWidth: .infinity, alignment: .leading) }
                    .background(Color.black).foregroundStyle(.white)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("Fermer", "Close")) { teleprompter = false } } }
            }.preferredColorScheme(.dark)
        }
        .onAppear {
            isVisible = true
            if restoredDraft {
                if kind == .voice, duration == 0, let source { setAudioSource(source) }
                return
            }
            if kind == .shortform || kind == .voice { loadScriptDraft() }
            if kind == .voice {
                if let saved = StudioNarrationSettings.restore(settingsData) {
                    narrationLocale = voiceLocales.contains(saved.locale) ? saved.locale : ""
                    pitch = saved.pitch
                    rate = saved.rate
                    voiceID = voices.contains(where: { $0.identifier == saved.voice }) ? saved.voice : ""
                }
            }
            restoredDraft = true
        }
        .onChange(of: imageRevision) { _ in
            if kind == .image { output = nil; showOriginal = false }
        }
        .onChange(of: start) { _ in if kind == .video { output = nil } }
        .onChange(of: end) { _ in if kind == .video { output = nil } }
        .onChange(of: captionScopeIsClip) { _ in if kind == .video { output = nil } }
        .onChange(of: recognitionLanguage) { _ in stopRecognition() }
        .onChange(of: currentSettings) { settings in
            guard kind == .voice, restoredDraft, let data = try? JSONEncoder().encode(settings),
                  data != settingsData else { return }
            settingsData = data
            invalidateNarrationOutput()
        }
        .onChange(of: script) { value in
            guard restoredDraft else { return }
            guard kind == .shortform || kind == .voice, scriptOwner.matchesCurrent() else { return }
            if kind == .shortform { cancelScriptGeneration(); output = nil }
            else { invalidateNarrationOutput() }
            let storedText = kind == .shortform ? shortDraft : voiceDraft
            guard value.count <= 20_000, storedText == scriptBaseline || storedText == value else {
                scriptConflict = true
                return
            }
            if storedText != value {
                if kind == .shortform { shortDraft = value } else { voiceDraft = value }
            }
            scriptConflict = (kind == .shortform ? shortDraft : voiceDraft) != value
            if !scriptConflict { scriptBaseline = value }
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                if recording { finishRecording() }
                stopRecognition()
                cancelNarrationExport()
                cancelScriptGeneration()
                cancelVideoExport()
                cancelAudioExport()
                cancelAudioEnvelope(clear: false)
                player?.pause()
                speech.stopSpeaking(at: .immediate)
                if phase == .background { invalidateRecordingPermission() }
            }
        }
        .onDisappear {
            isVisible = false
            cancelMovieImport()
            invalidateRecordingPermission()
            audioLoadToken = UUID()
            cancelAudioEnvelope(clear: true)
            cancelAudioExport()
            cancelVideoExport()
            cancelNarrationExport()
            cancelScriptGeneration()
            player?.pause()
            speech.stopSpeaking(at: .immediate)
            if recording { finishRecording() }
            stopRecognition()
        }
    }

    private var importButton: some View {
        Button { picking = true } label: {
            Label(importTitle, systemImage: "folder")
        }
    }

    private var importTitle: String {
        switch kind {
        case .shortform: return t("Importer un scénario texte (.txt)", "Import a text script (.txt)")
        case .video: return t("Importer une vidéo depuis Fichiers", "Import video from Files")
        case .image: return t("Importer une image depuis Fichiers", "Import image from Files")
        case .voice: return t("Importer un fichier audio", "Import an audio file")
        }
    }

    @State private var imagePanel = 0
    @GestureState private var comparing = false
    @State private var zoom: CGFloat = 1
    @State private var pan = CGSize.zero
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag = CGSize.zero

    private func boundedPan(_ offset: CGSize, size: CGSize, scale: CGFloat) -> CGSize {
        let x = size.width * (scale - 1) / 2
        let y = size.height * (scale - 1) / 2
        return CGSize(width: min(x, max(-x, offset.width)), height: min(y, max(-y, offset.height)))
    }

    private func canvas(_ original: UIImage) -> some View {
        let preview = (showOriginal || comparing) ? original : rendered(original, preview: true)
        return GeometryReader { frame in
            let scale = min(5, max(1, zoom * pinch))
            let offset = CGSize(width: pan.width + drag.width, height: pan.height + drag.height)
            ZStack {
                Color.black
                if let preview {
                    Image(uiImage: preview).resizable().scaledToFit()
                        .scaleEffect(scale)
                        .offset(boundedPan(offset, size: frame.size, scale: scale))
                } else {
                    Text(t("Aperçu indisponible.", "Preview unavailable."))
                }
            }
            .contentShape(Rectangle())
            .gesture(MagnificationGesture().updating($pinch) { value, state, _ in state = value }
                .onEnded { value in
                    zoom = min(5, max(1, zoom * value))
                    pan = boundedPan(pan, size: frame.size, scale: zoom)
                })
            .simultaneousGesture(DragGesture(minimumDistance: 5)
                .updating($drag) { value, state, _ in if zoom > 1 { state = value.translation } }
                .onEnded { value in
                    pan = boundedPan(CGSize(width: pan.width + value.translation.width, height: pan.height + value.translation.height), size: frame.size, scale: zoom)
                })
            .simultaneousGesture(LongPressGesture(minimumDuration: 0.25, maximumDistance: 8)
                .sequenced(before: DragGesture(minimumDistance: 0))
                .updating($comparing) { value, state, _ in
                    if case .second(true, _) = value { state = true }
                })
            .onTapGesture(count: 2) { zoom = zoom > 1 ? 1 : 2; pan = .zero }
        }
        .frame(height: verticalSize == .compact ? 112 : 244)
        .clipped()
    }

    private func look(_ original: UIImage, _ label: String, _ sat: Double, _ light: Double, _ tone: Double) -> some View {
        Button { rememberEdit(); setImageLook(sat, light, tone) } label: {
            VStack {
                if let thumbnail = rendered(original, preview: true, preset: (sat, light, tone)) {
                    Image(uiImage: thumbnail).resizable().scaledToFill().frame(width: 72, height: 66)
                        .clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityHidden(true)
                }
                Text(label).font(.caption)
            }
        }.buttonStyle(.borderless)
    }
    @Environment(\.verticalSizeClass) private var verticalSize
    private struct Edit: Codable {
        let saturation, brightness, contrast: Double
        let ratio: String
        let turns: Int
        let position: Double
    }
    private struct ImageRecipe: Codable {
        let version: String
        let current: Edit
        let undo, redo: [Edit]
        let format: String
        let quality: Double

        var valid: Bool {
            guard version == "VEKAID-IMAGE-1", undo.count + redo.count <= 20,
                  ["jpg", "png"].contains(format), (0.6...1).contains(quality) else { return false }
            return ([current] + undo + redo).allSatisfy { edit in
                (0...2).contains(edit.saturation) && (-0.5...0.5).contains(edit.brightness)
                    && (0.5...1.5).contains(edit.contrast) && (0...1).contains(edit.position)
                    && (0...3).contains(edit.turns)
                    && ["original", "1:1", "4:5", "9:16", "16:9"].contains(edit.ratio)
            }
        }
    }

    @State private var imageDocument: StudioImageDocument?
    @State private var writingImageProject = false
    @State private var pickingImageProject = false
    @State private var confirmImageReplacement = false

    private func exportProject() {
        let recipe = ImageRecipe(version: "VEKAID-IMAGE-1", current: currentEdit, undo: previousEdits,
                                 redo: undoneEdits, format: imageFormat, quality: jpegQuality)
        guard scriptOwner.matchesCurrent(), let pixels = image?.cgImage, recipe.valid,
              let header = try? JSONEncoder().encode(recipe) else {
            error = t("Impossible de préparer le projet.", "Could not prepare project.")
            return
        }
        error = nil
        imageDocument = StudioImageDocument(header: header, pixels: pixels)
        writingImageProject = true
    }

    private func openImageProject(_ file: URL) throws {
        let access = file.startAccessingSecurityScopedResource()
        defer { if access { file.stopAccessingSecurityScopedResource() } }
        let info = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        let limit = 64 * 1024 * 1024 + 16_385
        guard scriptOwner.matchesCurrent(), info.isRegularFile == true, info.isSymbolicLink != true,
              let size = info.fileSize, (1...limit).contains(size) else { throw CocoaError(.fileReadCorruptFile) }
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        guard let header = try handle.read(upToCount: 16_385), let split = header.firstIndex(of: 10),
              let recipe = try? JSONDecoder().decode(ImageRecipe.self, from: header.prefix(upTo: split)),
              recipe.valid else { throw CocoaError(.fileReadCorruptFile) }
        try handle.seek(toOffset: UInt64(split + 1))
        guard let raw = try handle.read(upToCount: limit + 1), raw.count == size - split - 1,
              let input = CGImageSourceCreateWithData(raw as CFData, nil),
              let type = CGImageSourceGetType(input), (type as String) == UTType.png.identifier,
              CGImageSourceGetCount(input) == 1,
              let props = CGImageSourceCopyPropertiesAtIndex(input, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int, (1...3072).contains(w),
              let h = props[kCGImagePropertyPixelHeight] as? Int, (1...3072).contains(h),
              let pixels = CGImageSourceCreateImageAtIndex(input, 0, nil),
              CGImageSourceGetStatusAtIndex(input, 0) == .statusComplete,
              scriptOwner.matchesCurrent() else { throw CocoaError(.fileReadCorruptFile) }
        image = UIImage(cgImage: pixels)
        source = nil
        output = nil
        imageExportInfo = ""
        imagePanel = 0
        zoom = 1
        pan = .zero
        showOriginal = false
        applyEdit(recipe.current)
        previousEdits = recipe.undo
        undoneEdits = recipe.redo
        imageFormat = recipe.format
        jpegQuality = recipe.quality
        error = nil
    }

    private var imageProjectControls: some View {
        Group {
            if image != nil {
                Button(action: exportProject) {
                    Label(t("Enregistrer le projet dans Fichiers", "Save project to Files"), systemImage: "square.and.arrow.down")
                }
                Text(t("Le projet contient la photo avant retouche (3 072 px maximum) et son historique. Pour partager uniquement le résultat, utilise Export.",
                       "The project includes the unedited working photo (up to 3,072 px) and edit history. Use Export to share only the result."))
                    .font(.footnote)
            }
            Button {
                if image == nil { pickingImageProject = true } else { confirmImageReplacement = true }
            } label: {
                Label(t("Ouvrir un projet VEKAID Image", "Open a VEKAID Image project"), systemImage: "folder")
            }
            .confirmationDialog(t("Remplacer la photo et ses retouches non enregistrées ?", "Replace the photo and unsaved edits?"),
                                isPresented: $confirmImageReplacement, titleVisibility: .visible) {
                Button(t("Choisir un projet", "Choose project")) { pickingImageProject = true }
                Button(t("Annuler", "Cancel"), role: .cancel) {}
            }
        }
        .buttonStyle(.borderless)
    }

    @State private var previousEdits: [Edit] = []
    @State private var undoneEdits: [Edit] = []
    private var currentEdit: Edit {
        Edit(saturation: saturation, brightness: brightness, contrast: contrast, ratio: cropRatio, turns: quarterTurns, position: cropPosition)
    }
    private func rememberEdit() {
        previousEdits = Array(previousEdits.suffix(19)) + [currentEdit]
        undoneEdits.removeAll()
    }
    private func undoEdit() {
        guard let edit = previousEdits.popLast() else { return }
        undoneEdits.append(currentEdit)
        applyEdit(edit)
    }
    private func redoEdit() {
        guard let edit = undoneEdits.popLast() else { return }
        previousEdits.append(currentEdit)
        applyEdit(edit)
    }
    private func applyEdit(_ edit: Edit) {
        setImageLook(edit.saturation, edit.brightness, edit.contrast)
        cropRatio = edit.ratio
        quarterTurns = edit.turns
        cropPosition = edit.position
    }

    private func imagePreview(_ original: UIImage) -> some View {
        VStack(spacing: 4) {
            canvas(original)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(showOriginal ? t("Image originale", "Original image") : t("Aperçu retouché", "Edited preview"))
                .accessibilityValue(Double(zoom).formatted(.number.precision(.fractionLength(1))) + "×")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: zoom = min(5, zoom + 0.5)
                    case .decrement: zoom = max(1, zoom - 0.5)
                    @unknown default: return
                    }
                    pan = .zero
                }
            ScrollView(.horizontal, showsIndicators: true) {
            HStack(spacing: 12) {
                Button { showOriginal.toggle() } label: {
                    Label(showOriginal || comparing ? t("Original", "Original") : t("Comparer", "Compare"), systemImage: "square.on.square")
                }
                Button(action: undoEdit) { Image(systemName: "arrow.uturn.backward").frame(width: 44, height: 44) }
                    .disabled(previousEdits.isEmpty).accessibilityLabel(t("Annuler la retouche", "Undo edit"))
                Button(action: redoEdit) { Image(systemName: "arrow.uturn.forward").frame(width: 44, height: 44) }
                    .disabled(undoneEdits.isEmpty).accessibilityLabel(t("Rétablir la retouche", "Redo edit"))
                if zoom > 1 {
                    Button("1×") { zoom = 1; pan = .zero }.accessibilityLabel(t("Réinitialiser le zoom", "Reset zoom"))
                }
                Button(t("Exporter", "Export")) { imagePanel = 5; showOriginal = false }
            }.padding(.horizontal)
            }
        }.background(.regularMaterial)
    }

    private func adjustment(_ name: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        VStack {
            HStack {
                Text(name)
                Spacer()
                Text(value.wrappedValue.formatted(.number.precision(.fractionLength(2)))).monospacedDigit()
                let neutral = (range.lowerBound + range.upperBound) / 2
                Button {
                    rememberEdit()
                    value.wrappedValue = neutral
                } label: {
                    Image(systemName: "arrow.counterclockwise").frame(width: 44, height: 44)
                }.buttonStyle(.borderless)
                    .disabled(abs(value.wrappedValue - neutral) < 0.0001)
                    .accessibilityLabel(t("Réinitialiser ", "Reset ") + name)
            }
            Slider(value: value, in: range, step: 0.01, onEditingChanged: { editing in if editing { rememberEdit() } })
                .accessibilityLabel(name)
        }
    }

    @ViewBuilder private var imageTool: some View {
        if let image {
            let tools = [t("Lumière", "Light"), t("Contraste", "Contrast"), t("Saturation", "Saturation"), t("Cadrage", "Crop"), t("Filtres", "Filters"), t("Export", "Export")]
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(tools.indices, id: \.self) { i in
                        Button(tools[i]) { imagePanel = i }
                            .buttonStyle(.bordered).tint(imagePanel == i ? Color.primary : Color.secondary)
                            .accessibilityAddTraits(imagePanel == i ? .isSelected : [])
                    }
                }
            }
            switch imagePanel {
            case 0: adjustment(tools[0], $brightness, -0.5...0.5)
            case 1: adjustment(tools[1], $contrast, 0.5...1.5)
            case 2: adjustment(tools[2], $saturation, 0...2)
            case 3:
                Picker(t("Format du recadrage", "Crop aspect ratio"), selection: Binding(get: { cropRatio }, set: { rememberEdit(); cropRatio = $0; cropPosition = 0.5 })) {
                    Text("Original").tag("original")
                    ForEach(["1:1", "4:5", "9:16", "16:9"], id: \.self) { Text($0).tag($0) }
                }
                if cropRatio != "original" {
                    adjustment(t("Position du cadre", "Crop position"), $cropPosition, 0...1)
                    Text(t("Déplace le cadre de gauche à droite ou de haut en bas selon le format. 0,50 centre le sujet. Le zoom sert uniquement à inspecter l’image.",
                           "Move the crop left to right or top to bottom depending on the format. 0.50 centers it. Zoom only changes the preview."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button { rememberEdit(); quarterTurns = (quarterTurns + 1) % 4; cropPosition = 0.5 } label: {
                    Label(t("Pivoter de 90°", "Rotate 90°"), systemImage: "rotate.right")
                }
            case 4:
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        look(image, t("Naturel", "Natural"), 1, 0, 1)
                        look(image, t("Noir et blanc", "Monochrome"), 0, 0, 1.12)
                        look(image, t("Mat", "Matte"), 0.82, 0.05, 0.85)
                        look(image, t("Intense", "Vivid"), 1.45, 0.01, 1.16)
                    }
                }
            default:
                Picker(t("Fichier de sortie", "Output file"), selection: $imageFormat) {
                    Text("JPEG").tag("jpg")
                    Text("PNG").tag("png")
                }
                if imageFormat == "jpg" {
                    Text(t("Qualité JPEG", "JPEG quality") + " · " + String(Int(jpegQuality * 100)) + " %")
                    Slider(value: $jpegQuality, in: 0.6...1.0)
                }
                Button(t("Créer le fichier retouché", "Create edited file")) {
                    guard let result = rendered(image) else { error = t("Retouche impossible.", "Edit failed."); return }
                    let bytes = imageFormat == "png" ? result.pngData() : result.jpegData(compressionQuality: CGFloat(jpegQuality))
                    guard let bytes else { error = t("Encodage impossible.", "Encoding failed."); return }
                    if let pixels = result.cgImage {
                        imageExportInfo = "\(imageFormat.uppercased()) · \(pixels.width) × \(pixels.height) px · " +
                            ByteCountFormatter.string(fromByteCount: Int64(bytes.count), countStyle: .file)
                    }
                    save(bytes, ext: imageFormat)
                }
            }
            Button(t("Réinitialiser", "Reset")) {
                rememberEdit()
                setImageLook(1, 0, 1); cropRatio = "original"; cropPosition = 0.5; quarterTurns = 0; showOriginal = false
            }
        }
        importButton
        imageProjectControls
    }

    private func setImageLook(_ newSaturation: Double, _ newBrightness: Double, _ newContrast: Double) {
        saturation = newSaturation; brightness = newBrightness; contrast = newContrast
        showOriginal = false
    }

    private func rendered(_ image: UIImage, preview: Bool = false, preset: (Double, Double, Double)? = nil) -> UIImage? {
        guard var ci = CIImage(image: image) else { return nil }
        if quarterTurns != 0 {
            ci = ci.oriented(forExifOrientation: [1, 6, 3, 8][quarterTurns])
        }
        let ratios: [String: CGFloat] = ["1:1": 1, "4:5": 4.0 / 5.0, "9:16": 9.0 / 16.0, "16:9": 16.0 / 9.0]
        if let ratio = ratios[cropRatio] {
            let extent = ci.extent
            let width = min(extent.width, extent.height * ratio)
            let height = min(extent.height, extent.width / ratio)
            let fraction = CGFloat(min(1, max(0, cropPosition)))
            let left = extent.minX + (extent.width - width) * fraction
            let bottom = extent.minY + (extent.height - height) * (1 - fraction)
            ci = ci.cropped(to: CGRect(x: left, y: bottom, width: width, height: height).integral.intersection(extent))
        }
        if preview {
            let longest = max(ci.extent.width, ci.extent.height)
            let limit: CGFloat = preset == nil ? 1024 : 180
            if longest > limit {
                let scale = limit / longest
                ci = ci.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            }
        }
        let filter = CIFilter.colorControls()
        filter.inputImage = ci
        filter.saturation = Float(preset?.0 ?? saturation)
        filter.brightness = Float(preset?.1 ?? brightness)
        filter.contrast = Float(preset?.2 ?? contrast)
        guard let result = filter.outputImage, let cg = Self.imageContext.createCGImage(result, from: result.extent) else { return nil }
        return UIImage(cgImage: cg)
    }

    @ViewBuilder private var videoTool: some View {
        NavigationLink {
            NativeStudioStoryboardView(language: language)
        } label: {
            Label(t("Créer un storyboard", "Create a storyboard"), systemImage: "rectangle.split.3x1")
        }
        NavigationLink {
            NativeVideoAssemblyView(language: language)
        } label: {
            Label(t("Assembler plusieurs clips", "Assemble multiple clips"), systemImage: "film.stack")
        }
        PhotosPicker(selection: $pickedMovie, matching: .videos, preferredItemEncoding: .current) {
            Label(t("Importer une vidéo de Photos", "Import a video from Photos"), systemImage: "photo.on.rectangle")
        }
        .onChange(of: pickedMovie) { if let item = $0 { prepareMovie(photo: item) } }
        .disabled(exporting || movieImport != nil)
        importButton.disabled(exporting || movieImport != nil)
        if movieImport != nil {
            ProgressView(t("Vérification de la vidéo…", "Checking video…"))
            Button(t("Annuler l’import", "Cancel import"), role: .cancel, action: cancelMovieImport)
        } else if let player {
            VideoPlayer(player: player).frame(height: 240)
            TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                let seconds = player.currentTime().seconds
                let visible = captions.filter { $0.start <= seconds && seconds < $0.end }
                    .sorted { $0.start < $1.start }
                Text(visible.isEmpty ? t("Aucun sous-titre à cet instant", "No caption at this time") : visible.map(\.text).joined(separator: "\n"))
                    .font(.subheadline).frame(maxWidth: .infinity, alignment: .center)
                    .padding(8).foregroundStyle(.secondary)
            }
            if duration > 0 {
                Text(t("Découpage vidéo", "Video trim")).font(.headline)
                Text(t("Début", "Start") + ": " + String(format: "%.1f s", start))
                Slider(value: $start, in: 0...duration).disabled(exporting)
                Text(t("Fin", "End") + ": " + String(format: "%.1f s", end))
                Slider(value: $end, in: 0...duration).disabled(exporting)
                Button(t("Exporter la séquence", "Export clip")) { trimVideo() }.disabled(exporting || end <= start)
                if videoExportSession != nil {
                    Button(t("Annuler l’export vidéo", "Cancel video export"), action: cancelVideoExport)
                }
                Text(t("Sous-titres indépendants", "Independent captions")).font(.headline)
                Group {
                    Text(t("Début du sous-titre", "Caption start") + ": " + String(format: "%.1f s", captionStart))
                    Slider(value: $captionStart, in: 0...duration)
                    Text(t("Fin du sous-titre", "Caption end") + ": " + String(format: "%.1f s", captionEnd))
                    Slider(value: $captionEnd, in: 0...duration)
                    Button(t("Placer le début à la lecture actuelle", "Set start at current playback")) {
                        let time = player.currentTime().seconds
                        if time.isFinite {
                            captionStart = min(max(0, time), duration)
                            captionEnd = min(duration, max(captionEnd, captionStart + 2))
                        }
                    }
                    TextField(t("Texte du sous-titre", "Caption text"), text: $captionText)
                    Button(editingCaptionID == nil ? t("Ajouter ce sous-titre", "Add caption") : t("Enregistrer le sous-titre", "Save caption")) {
                        let text = String(captionText.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
                        guard !text.isEmpty else { return }
                        let entry = NativeStudioCaption(id: editingCaptionID ?? UUID(), start: captionStart, end: captionEnd, text: text)
                        if let index = captions.firstIndex(where: { $0.id == entry.id }) { captions[index] = entry }
                        else if editingCaptionID == nil && captions.count < 200 { captions.append(entry) }
                        resetCaptionEditor()
                        output = nil
                    }.disabled(captionEnd - captionStart < 0.001 || captionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (editingCaptionID == nil && captions.count >= 200))
                    if editingCaptionID != nil {
                        Button(t("Annuler la modification", "Cancel edit"), action: resetCaptionEditor)
                    }
                    ForEach(captions.sorted { $0.start < $1.start }) { caption in
                        VStack(alignment: .leading) {
                            Text(String(format: "%.1f–%.1f s", caption.start, caption.end)).font(.caption.monospacedDigit())
                            Text(caption.text)
                            HStack {
                                Button(t("Modifier", "Edit")) {
                                    editingCaptionID = caption.id
                                    captionStart = caption.start; captionEnd = caption.end; captionText = caption.text
                                }
                                Button(t("Voir", "Preview")) {
                                    player.pause()
                                    player.seek(to: CMTime(seconds: caption.start, preferredTimescale: 600))
                                }
                                Button(role: .destructive) {
                                    captions.removeAll { $0.id == caption.id }
                                    if editingCaptionID == caption.id { resetCaptionEditor() }
                                    output = nil
                                } label: { Label(t("Supprimer", "Delete"), systemImage: "trash") }
                            }.buttonStyle(.borderless)
                        }
                    }
                    Picker(t("Chronologie SRT", "SRT timeline"), selection: $captionScopeIsClip) {
                        Text(t("Vidéo originale", "Original video")).tag(false)
                        Text(t("Extrait découpé (recalé à zéro)", "Trimmed clip (rebased to zero)")).tag(true)
                    }
                    Text(t("Fichier SRT séparé ; les sous-titres ne sont pas incrustés dans le MP4.", "Separate SRT file; captions are not burned into the MP4."))
                        .font(.footnote).foregroundStyle(.secondary)
                    Button(t("Exporter les sous-titres SRT", "Export SRT captions")) {
                        let entries = captionScopeIsClip ? NativeStudioCaption.clipped(captions, start: start, end: end) : captions
                        guard !entries.isEmpty else { error = t("Aucun sous-titre dans cet extrait.", "No captions in this clip."); return }
                        save(Data(NativeStudioCaption.srt(entries).utf8), ext: "srt")
                    }.disabled(captions.isEmpty || (captionScopeIsClip && end <= start))
                }.disabled(exporting)

            }
        }
    }

    @State private var keyPhrase = ""
    private var requiredPhrase: String { keyPhrase.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var suggestionReview: some View {
        let rows = generatedDraft.split(whereSeparator: { $0.isNewline })
            .map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let fits = (1...40).contains(rows.count) && rows.allSatisfy { $0.utf16.count <= 1000 }
        let marked = rows.contains { row in
            ["# ", "## ", "- ", "* ", "```", "> "].contains(where: { row.hasPrefix($0) }) || row.contains("**")
        }
        let repeated = Set(rows.map { $0.lowercased() }).count < rows.count
        return VStack(alignment: .leading, spacing: 6) {
            Label(t("\(rows.count) lignes de narration", "\(rows.count) narration lines"), systemImage: "text.alignleft")
            if !fits {
                Text(t("Avant le storyboard, répartis la narration sur 1 à 40 lignes de 1 000 caractères maximum.", "Before storyboarding, use 1–40 lines of up to 1,000 characters each."))
            }
            if marked { Text(t("Mise en forme détectée. Retire les balises avant la lecture vocale.", "Formatting detected. Remove markup before narration.")) }
            if repeated { Text(t("Des lignes sont répétées. Vérifie le rythme et le contenu.", "Repeated lines detected. Review the pacing and wording.")) }
            if !requiredPhrase.isEmpty && !generatedDraft.contains(requiredPhrase) {
                Label(t("Expression absente de la proposition", "Requested phrase missing from suggestion"), systemImage: "exclamationmark.triangle")
            }
        }.font(.footnote)
    }

    @ViewBuilder private var shortformTool: some View {
        NavigationLink {
            NativeStudioStoryboardView(language: language)
        } label: {
            Label(t("Créer un storyboard", "Create a storyboard"), systemImage: "rectangle.split.3x1")
        }
        Text(t("Accroche, plans et conclusion", "Hook, shots and ending")).font(.headline)
        TextEditor(text: scriptInput).frame(minHeight: 180)
        importButton.disabled(pendingText != nil)
        textImportPreview
        NavigationLink {
            AnyView(NativeStudioToolkit(kind: .video, language: language))
        } label: {
            Label(t("Importer et monter des vidéos dans Video Studio", "Import and edit clips in Video Studio"), systemImage: "film")
        }
        Button(t("Ajouter une structure", "Add structure")) {
            scriptInput.wrappedValue = script + (script.isEmpty ? "" : "\n\n") + t("Accroche —\nPlan 1 —\nPlan 2 —\nConclusion —", "Hook —\nShot 1 —\nShot 2 —\nEnding —")
        }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable {
            TextField(t("Expression à conserver (facultatif)", "Phrase to preserve (optional)"), text: Binding(
                get: { keyPhrase }, set: { keyPhrase = String($0.prefix(100)) }
            )).disabled(generatingDraft).autocorrectionDisabled()
            Button(t("Proposer un scénario avec l’IA locale", "Suggest a script with on-device AI")) {
                generateScript()
            }.disabled(generatingDraft || !generatedDraft.isEmpty || script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            if generatingDraft {
                ProgressView()
                Button(t("Annuler la proposition", "Cancel suggestion"), action: cancelScriptGeneration)
            }

        } else {
            Text(t("Le modèle Apple local n’est pas disponible ; les outils manuels restent utilisables.", "The on-device Apple model is unavailable; manual tools remain usable."))
                .font(.footnote).foregroundStyle(.secondary)
        }
        #endif
        // A saved response remains readable even when the device model is unavailable.
        if !generatedDraft.isEmpty {
            Text(t("Proposition enregistrée · à vérifier", "Saved suggestion · review before use")).font(.headline)
            suggestionReview
            Text(verbatim: generatedDraft).textSelection(.enabled)
            ShareLink(item: generatedDraft) { Label(t("Partager la proposition", "Share suggestion"), systemImage: "square.and.arrow.up") }
            let combined = script.isEmpty ? generatedDraft : script + "\n\n" + generatedDraft
            if combined.count <= 20_000 {
                Button(t("Ajouter à mon brouillon", "Add to my draft")) {
                    guard scriptOwner.matchesCurrent(), !scriptConflict, shortDraft == scriptBaseline else {
                        scriptConflict = true
                        return
                    }
                    shortDraft = combined
                    guard shortDraft == combined else { scriptConflict = true; return }
                    scriptBaseline = combined
                    script = combined
                    generatedDraft = ""
                }
            } else {
                Text(t("Le texte dépasserait 20 000 caractères. Raccourcis le brouillon ou partage la proposition séparément.", "The text would exceed 20,000 characters. Shorten the draft or share the suggestion separately."))
                    .font(.footnote)
            }
            Button(t("Ignorer la proposition", "Discard suggestion"), role: .destructive) { generatedDraft = "" }
        }
        Button(t("Téléprompteur", "Teleprompter")) { teleprompter = true }.disabled(script.isEmpty)
        Button(t("Exporter le scénario", "Export script")) { save(Data(script.utf8), ext: "txt") }.disabled(script.isEmpty)
    }

    @ViewBuilder private var voiceTool: some View {
        Text(t("Narration locale de prévisualisation", "Local narration preview")).font(.headline)
        Text(t("Les voix disponibles dépendent de l’iPhone. Ce moteur n’est pas une voix neuronale VEKAID.", "Available voices depend on the iPhone. This is not a VEKAID neural voice.")).font(.footnote).foregroundStyle(.secondary)
        TextEditor(text: scriptInput).frame(minHeight: 140).disabled(exporting)
        narrationControls
        Button(t("Écouter un extrait comparatif", "Preview a comparison sample")) {
            let excerpt = String(script.trimmingCharacters(in: .whitespacesAndNewlines).prefix(240))
            guard !excerpt.isEmpty, let utterance = narration(text: excerpt) else { return }
            player?.pause()
            speech.stopSpeaking(at: .immediate)
            speech.speak(utterance)
        }.disabled(recording || recognizing || exporting || voices.isEmpty || script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Button(t("Écouter", "Listen")) {
            guard let utterance = narration() else { return }
            player?.pause()
            speech.stopSpeaking(at: .immediate)
            speech.speak(utterance)
        }.disabled(recording || recognizing || exporting || voices.isEmpty || script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        HStack {
            Button(t("Pause", "Pause")) { speech.pauseSpeaking(at: .word) }
            Button(t("Reprendre", "Resume")) { speech.continueSpeaking() }
            Button(t("Arrêter", "Stop")) { speech.stopSpeaking(at: .immediate) }
        }.buttonStyle(.borderless)
        importButton.disabled(recording || recognizing || exporting)
        if recording {
            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                ProgressView(value: Double(max(0, min(1, (recorder?.averagePower(forChannel: 0) ?? -60) / 60 + 1))))
                    .accessibilityLabel(t("Niveau sonore", "Audio level"))
                    .onChange(of: context.date) { _ in recorder?.updateMeters() }
            }
            Button(t("Terminer l’enregistrement", "Finish recording")) { finishRecording() }
        } else {
            Button(t("Enregistrer ma voix", "Record my voice")) { beginRecording() }
                .disabled(recognizing || exporting || requestingRecordingPermission)
            if requestingRecordingPermission { ProgressView(t("Autorisation microphone", "Microphone permission")) }
        }
        if let player {
            HStack {
                Button(t("Lire l’audio", "Play audio")) {
                    speech.stopSpeaking(at: .immediate)
                    player.currentItem?.forwardPlaybackEndTime = .invalid
                    player.play()
                }
                Button(t("Pause audio", "Pause audio")) { player.pause() }
            }.buttonStyle(.borderless).disabled(recording || recognizing || exporting)
            if duration > 0 {
                audioClipControls
            }
            if let source {
                ShareLink(item: source) { Label(t("Partager l’audio", "Share audio"), systemImage: "square.and.arrow.up") }
                Picker(t("Langue de transcription", "Transcription language"), selection: $recognitionLanguage) {
                    Text(t("Langue de l’application", "App language")).tag("")
                    ForEach(recognitionLocales, id: \.self) { code in
                        Text(language.locale.localizedString(forIdentifier: code) ?? code).tag(code)
                    }
                }.disabled(recording || recognizing || exporting)
                if let code = resolvedRecognitionLocale {
                    Text(t("Langue utilisée", "Selected language") + ": " + (language.locale.localizedString(forIdentifier: code) ?? code))
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text(t("Choisis une langue de reconnaissance disponible.", "Choose an available recognition language."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Button(recognizing ? t("Annuler la transcription", "Cancel transcription") : t("Transcrire sur cet appareil", "Transcribe on this device")) {
                    if recognizing { stopRecognition() } else { transcribe(source) }
                }.disabled(recording || exporting || (!recognizing && resolvedRecognitionLocale == nil))
                if recognizing { ProgressView() }
                if !transcriptPreview.isEmpty {
                    Text(t("Transcription à vérifier", "Transcript to review")).font(.headline)
                    Text(transcriptPreview).textSelection(.enabled)
                    if transcriptPreview.count + script.count + (script.isEmpty ? 0 : 2) > 20_000 {
                        Text(t("Le brouillon serait trop long. Copie le texte ou réduis le brouillon avant de l’ajouter.", "The draft would be too long. Copy the text or shorten the draft before adding it."))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Button(t("Ajouter au brouillon sans écraser", "Append to draft without replacing")) {
                        guard transcriptAccount?.matchesCurrent() == true, transcriptSource == self.source, isVisible else {
                            stopRecognition(); return
                        }
                        let combined = script.isEmpty ? transcriptPreview : script + "\n\n" + transcriptPreview
                        guard combined.count <= 20_000 else { return }
                        script = combined
                        stopRecognition()
                    }.disabled(recording || recognizing || exporting || transcriptPreview.count + script.count + (script.isEmpty ? 0 : 2) > 20_000)
                    Button(t("Ignorer la transcription", "Discard transcript"), action: stopRecognition)
                }
            }
        }
        Button(t("Générer un fichier audio", "Generate audio file")) {
            guard let utterance = narration() else { return }
            player?.pause()
            speech.stopSpeaking(at: .immediate)
            invalidateNarrationOutput()
            let origin = NativeAccountLoadToken()
            let token = UUID()
            voiceExportToken = token
            writingNarration = true
            exporting = true; output = nil; error = nil
            voiceWriter.write(utterance) { result in
                guard token == voiceExportToken else {
                    if case .success(let file) = result { try? FileManager.default.removeItem(at: file) }
                    return
                }
                writingNarration = false; exporting = false
                guard origin.matchesCurrent(), isVisible else {
                    if case .success(let file) = result { try? FileManager.default.removeItem(at: file) }
                    return
                }
                switch result {
                case .success(let file): narrationOutput = file; output = file
                case .failure(let failure): error = failure.localizedDescription
                }
            }
        }.disabled(recording || recognizing || exporting || script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || voices.isEmpty)
        if writingNarration {
            Button(t("Annuler la génération", "Cancel generation"), action: cancelNarrationExport)
        }
        if let output, output == narrationOutput {
            Button(t("Modifier cette narration", "Edit this narration")) {
                setAudioSource(output)
            }.disabled(recording || recognizing || exporting)
        }
        Button(t("Exporter le texte", "Export text")) { save(Data(script.utf8), ext: "txt") }.disabled(script.isEmpty || exporting)
    }

    private func cancelScriptGeneration() {
        draftGenerationToken = UUID()
        draftGenerationTask?.cancel()
        draftGenerationTask = nil
        generatingDraft = false
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    private func generateScript() {
        guard SystemLanguageModel.default.isAvailable, !generatingDraft, generatedDraft.isEmpty, isVisible,
              scenePhase == .active else { return }
        let original = script
        guard original.count <= 6500 else {
            error = t("Réduis le scénario à 6 500 caractères pour que le modèle reçoive le brief complet.", "Shorten the script to 6,500 characters so the model receives the full brief.")
            return
        }
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let brief = requiredPhrase.isEmpty ? original : original + "\n\n" +
            t("Expression à reprendre exactement dans la narration : ", "Include this exact phrase in the narration: ") + requiredPhrase
        let origin = NativeAccountLoadToken()
        let token = UUID()
        draftGenerationToken = token
        generatingDraft = true; error = nil
        draftGenerationTask = Task { @MainActor in
            defer {
                if draftGenerationToken == token {
                    generatingDraft = false
                    draftGenerationTask = nil
                }
            }
            do {
                let session = LanguageModelSession(instructions: fr ?
                    "Écris uniquement la narration vidéo du projet décrit. Conserve son sujet, son public, ses noms, sa durée et le nombre de plans demandé. Sans indication, utilise six plans. Une ligne par plan, sans titre, numéro, Markdown ni ligne vide. Ouvre avec une accroche et termine par une conclusion. N’invente aucun fait. Réponds en français." :
                    "Write only the video narration for the supplied project. Keep its subject, audience, names, duration and requested shot count. Default to six shots. One line per shot, without headings, numbering, Markdown or blank lines. Start with a hook and end with a conclusion. Never invent facts. Respond in English.")
                let response = try await session.respond(to: brief)
                guard !Task.isCancelled, draftGenerationToken == token,
                      origin.matchesCurrent(), isVisible, scenePhase == .active,
                      script == original else { return }
                let candidate = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !candidate.isEmpty, candidate.count <= 12_000 else {
                    error = t("Réponse vide ou trop longue. Précise le nombre de plans.", "Empty or oversized response. Specify the number of shots.")
                    return
                }
                guard generatedDraft.isEmpty else { return }
                generatedDraft = candidate
            } catch {
                guard !Task.isCancelled, draftGenerationToken == token,
                      origin.matchesCurrent(), isVisible, scenePhase == .active,
                      script == original else { return }
                self.error = error.localizedDescription
            }
        }
    }
    #endif

    private func invalidateRecordingPermission() {
        recordingPermissionToken = UUID()
        requestingRecordingPermission = false
    }

    private func beginRecording() {
        guard isVisible, scenePhase == .active, !recording, !recognizing, !exporting,
              !requestingRecordingPermission else { return }
        let origin = NativeAccountLoadToken()
        let token = UUID()
        recordingPermissionToken = token
        requestingRecordingPermission = true
        AVAudioSession.sharedInstance().requestRecordPermission { allowed in
            DispatchQueue.main.async {
                guard recordingPermissionToken == token else { return }
                requestingRecordingPermission = false
                guard isVisible, origin.matchesCurrent() else { return }
                guard allowed else {
                    error = t("Autorisation microphone non accordée.", "Microphone permission not granted."); return
                }
                guard !recording, !recognizing, !exporting, scenePhase == .active else {
                    error = t("Appuie à nouveau pour commencer l’enregistrement.", "Tap again to start recording."); return
                }
                do {
                    player?.pause(); speech.stopSpeaking(at: .immediate)
                    let audio = AVAudioSession.sharedInstance()
                    try audio.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                    try audio.setActive(true)
                    let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-recording-" + UUID().uuidString).appendingPathExtension("m4a")
                    let item = try AVAudioRecorder(url: url, settings: [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 44100,
                        AVNumberOfChannelsKey: 1, AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                    ])
                    item.isMeteringEnabled = true
                    guard item.record() else { throw NSError(domain: "VEKAIDStudio", code: 2) }
                    recorder = item; recording = true; error = nil
                } catch {
                    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                    self.error = error.localizedDescription
                }
            }
        }
    }

    private func finishRecording() {
        guard let item = recorder else { return }
        item.stop()
        recording = false; recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        output = item.url
        setAudioSource(item.url)
    }

    private func stopRecognition() {
        recognitionToken = UUID()
        recognition?.cancel(); recognition = nil; speechRecognizer = nil; recognizing = false
        transcriptPreview = ""; transcriptAccount = nil; transcriptSource = nil
    }

    private func transcribe(_ url: URL) {
        stopRecognition()
        guard let code = resolvedRecognitionLocale, source == url, isVisible, scenePhase == .active else { return }
        let origin = NativeAccountLoadToken()
        let token = recognitionToken
        recognizing = true; error = nil
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                guard recognizing, token == recognitionToken else { return }
                guard origin.matchesCurrent(), source == url, isVisible, scenePhase == .active else { stopRecognition(); return }
                guard status == .authorized,
                      let recognizer = SFSpeechRecognizer(locale: Locale(identifier: code)),
                      recognizer.supportsOnDeviceRecognition, recognizer.isAvailable else {
                    recognizing = false
                    error = t("Reconnaissance locale indisponible ou non autorisée. Aucun audio envoyé.", "On-device recognition unavailable or not authorized. No audio uploaded.")
                    return
                }
                player?.pause()
                speech.stopSpeaking(at: .immediate)
                let request = SFSpeechURLRecognitionRequest(url: url)
                request.requiresOnDeviceRecognition = true
                request.shouldReportPartialResults = false
                speechRecognizer = recognizer
                recognition = recognizer.recognitionTask(with: request) { result, failure in
                    DispatchQueue.main.async {
                        guard token == recognitionToken, recognizing else { return }
                        guard origin.matchesCurrent(), source == url, isVisible, scenePhase == .active else {
                            stopRecognition(); return
                        }
                        if let result, result.isFinal {
                            let transcript = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                            recognizing = false; recognition = nil; speechRecognizer = nil
                            guard !transcript.isEmpty, transcript.count <= 20_000 else {
                                error = t("Transcription vide ou trop longue. Utilise un extrait audio plus court.", "Transcript empty or too long. Use a shorter audio clip.")
                                return
                            }
                            transcriptPreview = transcript
                            transcriptAccount = origin
                            transcriptSource = url
                        } else if let failure {
                            error = failure.localizedDescription; recognizing = false; recognition = nil; speechRecognizer = nil
                        }
                    }
                }
            }
        }
    }

    private func importFile(_ original: URL) throws {
        error = nil
        if kind == .video { prepareMovie(sourceFile: original); return }
        let access = original.startAccessingSecurityScopedResource()
        defer { if access { original.stopAccessingSecurityScopedResource() } }
        let size = try original.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        let limit = kind == .image ? 25 * 1024 * 1024 : kind == .shortform ? 100_000 : 200 * 1024 * 1024
        guard size > 0 && size <= limit else { error = t("Fichier vide ou trop volumineux pour cet outil.", "File empty or too large for this tool."); return }
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(original.pathExtension)
        try FileManager.default.copyItem(at: original, to: destination)
        if kind == .voice { source = destination; output = nil }
        switch kind {
        case .image:
            // Downsample the editable preview/output to bound memory on older iPhones.
            if let input = CGImageSourceCreateWithURL(destination as CFURL, nil),
               let cg = CGImageSourceCreateThumbnailAtIndex(input, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 3072] as CFDictionary) {
                source = destination; showOriginal = false
                zoom = 1; pan = .zero
                setImageLook(1, 0, 1)
                cropRatio = "original"; cropPosition = 0.5; quarterTurns = 0
                output = nil; imageExportInfo = ""
                previousEdits.removeAll()
                undoneEdits.removeAll()
                imagePanel = 0
                image = UIImage(cgImage: cg)
            } else { error = t("Image non lisible. Les retouches précédentes sont conservées.", "Unreadable image. Previous edits retained.") }
        case .video: return // Handled before the synchronous path for small documents.
        case .shortform:
            let incoming = try String(contentsOf: destination, encoding: .utf8)
            guard scriptOwner.matchesCurrent(), incoming.count <= 20_000,
                  !incoming.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                error = t("Import refusé. Choisis un texte UTF-8 de 1 à 20 000 caractères.", "Import rejected. Choose 1–20,000 characters of UTF-8 text.")
                return
            }
            pendingText = incoming
        case .voice: setAudioSource(destination)
        }
    }

    private func save(_ data: Data, ext: String) {
        do {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-" + UUID().uuidString).appendingPathExtension(ext)
            try data.write(to: url, options: .atomic)
            output = url; error = nil
        } catch { self.error = error.localizedDescription }
    }

    private func invalidateNarrationOutput() {
        guard let file = narrationOutput else { return }
        if output == file { output = nil }
        // Retain a narration explicitly selected as an audio editing source.
        if source != file { try? FileManager.default.removeItem(at: file) }
        narrationOutput = nil
    }

    private func cancelNarrationExport() {
        guard writingNarration else { return }
        voiceExportToken = UUID()
        voiceWriter.cancel()
        writingNarration = false; exporting = false
    }

    @ViewBuilder private var audioClipControls: some View {
        Text(t("Découper l’audio", "Trim audio")).font(.headline)
        audioEnvelopePreview
        Text(t("Début", "Start") + ": " + String(format: "%.2f s", start))
        Slider(value: Binding(get: { start }, set: { value in
            start = max(0, min(value, end - min(0.1, duration)))
            invalidateAudioClip()
        }), in: 0...duration)
        .accessibilityLabel(t("Début de l’audio", "Audio start"))
        .disabled(recording || recognizing || exporting)
        Text(t("Fin", "End") + ": " + String(format: "%.2f s", end))
        Slider(value: Binding(get: { end }, set: { value in
            end = min(duration, max(value, start + min(0.1, duration)))
            invalidateAudioClip()
        }), in: 0...duration)
        .accessibilityLabel(t("Fin de l’audio", "Audio end"))
        .disabled(recording || recognizing || exporting)
        Text(t("Durée sélectionnée", "Selected duration") + ": " + String(format: "%.2f s", end - start))
            .font(.caption).foregroundStyle(.secondary)
        Button(t("Écouter la sélection", "Listen to selection")) {
            guard let player, end > start else { return }
            speech.stopSpeaking(at: .immediate)
            player.pause()
            player.currentItem?.forwardPlaybackEndTime = CMTime(seconds: end, preferredTimescale: 600)
            player.seek(to: CMTime(seconds: start, preferredTimescale: 600),
                        toleranceBefore: .zero, toleranceAfter: .zero)
            player.play()
        }.disabled(recording || recognizing || exporting || end <= start)
        Button(t("Rétablir la durée", "Reset duration")) {
            start = 0; end = duration; invalidateAudioClip()
        }.disabled(recording || recognizing || exporting)
        Button(t("Exporter la sélection en M4A", "Export selection as M4A"), action: exportAudioClip)
            .disabled(recording || recognizing || exporting || end <= start)
        if audioExportSession != nil {
            Button(t("Annuler l’export audio", "Cancel audio export"), action: cancelAudioExport)
        }
    }

    @ViewBuilder private var audioEnvelopePreview: some View {
        if !audioEnvelope.isEmpty {
            let peaks = audioEnvelope
            let lower = start / duration
            let upper = end / duration
            Canvas { context, size in
                guard size.width > 0, size.height > 0 else { return }
                let step = size.width / CGFloat(peaks.count)
                for (index, peak) in peaks.enumerated() {
                    let fraction = (Double(index) + 0.5) / Double(peaks.count)
                    let selected = fraction >= lower && fraction <= upper
                    let height = max(2, CGFloat(peak) * size.height * 0.92)
                    let bar = CGRect(x: CGFloat(index) * step + step * 0.17,
                                     y: (size.height - height) / 2,
                                     width: step * 0.66, height: height)
                    context.fill(Path(bar), with: .color(selected ? VEKAIDTheme.accentSecondary : VEKAIDTheme.muted.opacity(0.35)))
                }
            }
            .frame(height: 76)
            .padding(8)
            .background(VEKAIDTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityLabel(t("Aperçu échantillonné des amplitudes, sélection entre le début et la fin.", "Sampled amplitude preview, selection between start and end."))
            Text(t("Aperçu échantillonné — les pics brefs peuvent ne pas apparaître.", "Sampled preview — brief peaks may not appear."))
                .font(.caption).foregroundStyle(.secondary)
        } else if envelopeTask != nil {
            ProgressView(t("Analyse locale de l’audio", "Analyzing audio locally"))
            Button(t("Annuler l’analyse", "Cancel analysis")) { cancelAudioEnvelope(clear: false) }
        } else {
            Button(t("Afficher la forme d’onde", "Show waveform"), action: generateAudioEnvelope)
                .disabled(recording || recognizing || exporting)
            if envelopeUnavailable {
                Text(t("Aperçu indisponible pour ce fichier. La découpe reste accessible.", "Preview unavailable for this file. Trimming remains available."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func cancelAudioEnvelope(clear: Bool) {
        envelopeToken = UUID()
        envelopeTask?.cancel()
        envelopeTask = nil
        if clear {
            audioEnvelope = []
            envelopeUnavailable = false
        }
    }

    private func generateAudioEnvelope() {
        guard isVisible, scenePhase == .active, !recording, !recognizing, !exporting,
              envelopeTask == nil, duration.isFinite, duration > 0, let source else { return }
        let origin = NativeAccountLoadToken()
        let token = UUID()
        envelopeToken = token
        envelopeUnavailable = false
        let worker = Task.detached(priority: .utility) { Self.sampleAudioEnvelope(source) }
        envelopeTask = worker
        Task { @MainActor in
            let values = await worker.value
            guard token == envelopeToken else { return }
            envelopeTask = nil
            guard origin.matchesCurrent(), isVisible, scenePhase == .active,
                  self.source == source, !worker.isCancelled else { return }
            audioEnvelope = values
            envelopeUnavailable = values.isEmpty
        }
    }

    // Bounded local random-access preview, never a full-file PCM allocation.
    // 72 evenly spaced windows of up to 2,048 frames; all channels are sampled.
    nonisolated private static func sampleAudioEnvelope(_ url: URL) -> [Double] {
        do {
            let audio = try AVAudioFile(forReading: url)
            let format = audio.processingFormat
            let total = audio.length
            let channels = Int(format.channelCount)
            guard total > 0, total <= 40_000_000_000, (1...8).contains(channels),
                  format.commonFormat == .pcmFormatFloat32, !format.isInterleaved,
                  let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 2_048) else { return [] }
            let bins = Int(min(72, total))
            var peaks: [Double] = []
            peaks.reserveCapacity(bins)
            for index in 0..<bins {
                guard !Task.isCancelled else { return [] }
                let low = total * Int64(index) / Int64(bins)
                let high = total * Int64(index + 1) / Int64(bins)
                let count = min(Int64(buffer.frameCapacity), high - low)
                guard count > 0 else { return [] }
                audio.framePosition = low + (high - low - count) / 2
                try audio.read(into: buffer, frameCount: AVAudioFrameCount(count))
                guard buffer.frameLength > 0, let data = buffer.floatChannelData else { return [] }
                var peak: Float = 0
                for channel in 0..<channels {
                    for frame in 0..<Int(buffer.frameLength) {
                        let value = data[channel][frame]
                        if value.isFinite { peak = max(peak, abs(value)) }
                    }
                }
                peaks.append(Double(min(1, peak)))
            }
            return peaks
        } catch { return [] }
    }

    private func setAudioSource(_ url: URL) {
        cancelAudioEnvelope(clear: true)
        stopRecognition()
        audioLoadToken = UUID()
        let token = audioLoadToken
        let origin = NativeAccountLoadToken()
        player?.pause()
        player = AVPlayer(url: url)
        source = url
        duration = 0; start = 0; end = 0
        audioClipOutput = nil
        Task { @MainActor in
            let asset = AVURLAsset(url: url)
            guard let track = try? await asset.loadTracks(withMediaType: .audio).first,
                  let range = try? await track.load(.timeRange),
                  let length = try? await asset.load(.duration),
                  range.duration.seconds.isFinite, range.duration.seconds > 0,
                  length.seconds.isFinite, length.seconds > 0 else {
                if audioLoadToken == token, origin.matchesCurrent(), isVisible { error = t("Audio non lisible.", "Audio could not be read.") }
                return
            }
            guard audioLoadToken == token, source == url, origin.matchesCurrent(), isVisible else { return }
            duration = length.seconds; end = duration
        }
    }

    private func invalidateAudioClip() {
        player?.pause()
        player?.currentItem?.forwardPlaybackEndTime = .invalid
        if let audioClipOutput, output == audioClipOutput { output = nil }
        audioClipOutput = nil
    }

    private func cancelAudioExport() {
        guard let session = audioExportSession else { return }
        audioExportToken = UUID()
        session.cancelExport()
        audioExportSession = nil
        exporting = false
    }

    private func exportAudioClip() {
        guard isVisible, scenePhase == .active, !exporting, !recording, !recognizing, let source,
              start.isFinite, end.isFinite, start >= 0, end <= duration, end > start,
              let session = AVAssetExportSession(asset: AVURLAsset(url: source), presetName: AVAssetExportPresetAppleM4A),
              session.supportedFileTypes.contains(.m4a) else { return }
        speech.stopSpeaking(at: .immediate)
        player?.pause()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-audio-" + UUID().uuidString + ".m4a")
        session.outputURL = url
        session.outputFileType = .m4a
        session.timeRange = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600),
                                        end: CMTime(seconds: end, preferredTimescale: 600))
        let token = UUID()
        let origin = NativeAccountLoadToken()
        audioExportToken = token
        audioExportSession = session
        exporting = true; output = nil; error = nil
        session.exportAsynchronously {
            DispatchQueue.main.async {
                guard audioExportToken == token else { try? FileManager.default.removeItem(at: url); return }
                guard origin.matchesCurrent(), isVisible, scenePhase == .active else {
                    audioExportSession = nil; exporting = false
                    try? FileManager.default.removeItem(at: url); return
                }
                audioExportSession = nil; exporting = false
                if session.status == .completed {
                    audioClipOutput = url; output = url
                } else {
                    try? FileManager.default.removeItem(at: url)
                    error = session.error?.localizedDescription ?? t("Export audio impossible.", "Audio export failed.")
                }
            }
        }
    }

    private func resetCaptionEditor() {
        editingCaptionID = nil
        captionText = ""
        captionStart = 0
        captionEnd = min(max(0, duration), 2)
    }

    private func cancelVideoExport() {
        guard let session = videoExportSession else { return }
        videoExportToken = UUID()
        videoExportSession = nil
        session.cancelExport()
        exporting = false
    }

    private func trimVideo() {
        guard !exporting, let source, start.isFinite, end.isFinite, start >= 0, end <= duration,
              end > start, let session = AVAssetExportSession(asset: AVURLAsset(url: source), presetName: AVAssetExportPresetHighestQuality) else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-" + UUID().uuidString).appendingPathExtension("mp4")
        guard session.supportedFileTypes.contains(.mp4) else { error = t("Format d’export non pris en charge.", "Unsupported output format."); return }
        let origin = NativeAccountLoadToken()
        let token = UUID()
        videoExportToken = token
        videoExportSession = session
        session.outputURL = url
        session.outputFileType = .mp4
        session.timeRange = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600), end: CMTime(seconds: end, preferredTimescale: 600))
        exporting = true; output = nil; error = nil
        session.exportAsynchronously {
            DispatchQueue.main.async {
                guard token == videoExportToken else {
                    try? FileManager.default.removeItem(at: url)
                    return
                }
                videoExportSession = nil
                exporting = false
                guard origin.matchesCurrent(), isVisible else {
                    try? FileManager.default.removeItem(at: url)
                    return
                }
                if session.status == .completed { output = url }
                else {
                    try? FileManager.default.removeItem(at: url)
                    error = session.error?.localizedDescription ?? t("Export impossible.", "Export failed.")
                }
            }
        }
    }
}
struct NativeStudioCaption: Identifiable {
    var id = UUID()
    let start: Double
    let end: Double
    let text: String

    static func clipped(_ captions: [Self], start: Double, end: Double) -> [Self] {
        guard start.isFinite, end.isFinite, start >= 0, end > start else { return [] }
        return captions.compactMap { caption in
            let lower = max(start, caption.start)
            let upper = min(end, caption.end)
            guard lower.isFinite, upper.isFinite, upper - lower >= 0.001 else { return nil }
            return Self(id: caption.id, start: lower - start, end: upper - start, text: caption.text)
        }
    }
    private static func stamp(_ seconds: Double) -> String {
        let bounded = seconds.isFinite ? min(max(0, seconds), 359_999_999) : 0
        let ms = Int((bounded * 1000).rounded())
        return String(format: "%02d:%02d:%02d,%03d", ms / 3_600_000, (ms / 60_000) % 60, (ms / 1000) % 60, ms % 1000)
    }
    static func srt(_ captions: [Self]) -> String {
        captions.sorted { lhs, rhs in
            lhs.start == rhs.start ? lhs.id.uuidString < rhs.id.uuidString : lhs.start < rhs.start
        }.enumerated().map { index, entry in
            "\(index + 1)\n\(stamp(entry.start)) --> \(stamp(entry.end))\n\(entry.text)\n"
        }.joined(separator: "\n")
    }
}
/// AVSpeechSynthesizer's documented buffer stream ends with an empty PCM buffer.
final class NativeStudioVoiceWriter {
    private let synthesizer = AVSpeechSynthesizer()
    private let lock = NSLock()
    private var active: UUID?
    private var url: URL?
    private var file: AVAudioFile?
    private var failure: Error?

    func cancel() {
        lock.lock()
        let previous = url
        active = nil; url = nil; file = nil; failure = nil
        lock.unlock()
        if let previous {
            synthesizer.stopSpeaking(at: .immediate)
            try? FileManager.default.removeItem(at: previous)
        }
    }

    func write(_ utterance: AVSpeechUtterance, completion: @escaping (Result<URL, Error>) -> Void) {
        cancel()
        let token = UUID()
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-voice-" + UUID().uuidString).appendingPathExtension("caf")
        lock.lock()
        active = token; url = destination
        lock.unlock()
        synthesizer.write(utterance) { [weak self] buffer in
            guard let self, let pcm = buffer as? AVAudioPCMBuffer else { return }
            self.lock.lock()
            guard self.active == token else { self.lock.unlock(); return }
            if pcm.frameLength == 0 {
                let hasAudio = self.file != nil
                self.file = nil
                let result: Result<URL, Error>
                if let failure = self.failure { result = .failure(failure) }
                else if hasAudio { result = .success(destination) }
                else { result = .failure(NSError(domain: "VEKAIDStudio", code: 1, userInfo: [NSLocalizedDescriptionKey: "No audio was produced."])) }
                self.active = nil; self.url = nil; self.failure = nil
                self.lock.unlock()
                if case .failure = result { try? FileManager.default.removeItem(at: destination) }
                DispatchQueue.main.async { completion(result) }
                return
            }
            if self.failure == nil {
                do {
                    if self.file == nil {
                        self.file = try AVAudioFile(forWriting: destination, settings: pcm.format.settings,
                                                   commonFormat: pcm.format.commonFormat, interleaved: pcm.format.isInterleaved)
                    }
                    try self.file?.write(from: pcm)
                } catch { self.failure = error }
            }
            self.lock.unlock()
        }
    }
}
#else
private struct NativeStudioToolkit: View {
    let kind: NativeStudioKind
    let language: NativeShellLocale
    var body: some View { Text("iPhone") }
}
#endif
