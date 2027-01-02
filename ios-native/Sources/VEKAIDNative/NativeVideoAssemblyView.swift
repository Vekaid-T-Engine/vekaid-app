#if os(iOS) && canImport(AVFoundation)
import SwiftUI
import AVFoundation
import AVKit
import QuickLook
import UniformTypeIdentifiers
import PhotosUI
import CoreTransferable

struct AssemblyPhotoMovie: Transferable, Sendable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            try Self.protectedCopy(of: received.file)
        }
    }

    nonisolated static func protectedCopy(of source: URL) throws -> Self {
        try Task.checkCancellation()
        let info = try source.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true,
              let bytes = info.fileSize, (1...209_715_200).contains(bytes) else { throw CocoaError(.fileReadTooLarge) }
        let ext = source.pathExtension.lowercased()
        let temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(["mov", "mp4", "m4v"].contains(ext) ? ext : "mov")
        do {
            try FileManager.default.copyItem(at: source, to: temporary)
            try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: temporary.path)
            guard try temporary.resourceValues(forKeys: [.fileSizeKey]).fileSize == bytes else {
                throw CocoaError(.fileReadCorruptFile)
            }
            try Task.checkCancellation()
            return Self(url: temporary)
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            throw error
        }
    }
}

/// Native local assembly, retaining source sound. Deliberately requires consistent
/// frame geometry to avoid rotated or cropped output without a compositing pipeline.
struct NativeVideoAssemblyView: View {
    let language: NativeShellLocale
    struct ScenePlan: Identifiable {
        let id: UUID
        let visual: String
        let dialogue: String
        let sound: String
        let seconds: Int
    }
    var projectID: UUID? = nil
    var plan: [ScenePlan] = []
    init(language: NativeShellLocale, projectID: UUID? = nil, plan: [ScenePlan] = []) {
        self.language = language
        self.projectID = projectID
        self.plan = plan
    }
    @State private var selectedShot: UUID?
    @State private var photoMovie: PhotosPickerItem?
    @State private var showingPhotos = false
    @State private var chooseSource = false

    @MainActor private func loadPhotoMovie(_ item: PhotosPickerItem) {
        guard !busy, visible, owner.matchesCurrent() else { photoMovie = nil; return }
        let ticket = UUID()
        operation = ticket; busy = true
        Task { @MainActor in
            do {
                guard let movie = try await item.loadTransferable(type: AssemblyPhotoMovie.self) else { throw CocoaError(.fileReadCorruptFile) }
                guard operation == ticket, visible, owner.matchesCurrent() else {
                    try? FileManager.default.removeItem(at: movie.url)
                    return
                }
                busy = false; photoMovie = nil
                add(movie.url, temporary: true)
            } catch {
                if operation == ticket {
                    busy = false; photoMovie = nil
                    notice = tr("Impossible de charger cette vidéo de Photos. Vérifie sa disponibilité et la limite de 200 Mo.", "Cannot load this video from Photos. Check availability and the 200 MB limit.")
                }
            }
        }
    }
    @State private var folder: URL?
    @State private var previousManifest: Data?
    @State private var failedLoad = false
    @State private var opened = false
    @State private var captionFile: URL?
    @State private var outputDetails = ""
    @State private var choosingVoice = false
    @State private var voiceTrack: URL?
    @State private var narrationPreview: URL?
    private static let voiceTypes = ["caf", "m4a", "wav", "mp3", "aiff"]

    @State private var voiceWriter = NativeStudioVoiceWriter()
    @State private var renderingVoice = false

    @MainActor private func stopNarrationRender() {
        guard renderingVoice else { return }
        operation = UUID()
        voiceWriter.cancel()
        renderingVoice = false
        busy = false
    }

    @State private var speedFactor = 1.0
    @State private var narrationGain = 1.0
    private static let narrationRates: [Double] = [0.85, 1, 1.15, 1.3]
    private var narrationScript: String {
        cues.map { cue in
            cue.text + (".!?…。！？؟".contains(cue.text.last ?? ".") ? "" : ".")
        }.joined(separator: "\n")
    }

    @MainActor private func renderNarration() {
        guard !busy, visible, phase == .active, voiceTrack == nil, !cues.isEmpty,
              owner.matchesCurrent(), persist() else { return }
        let preferences = NativeBriefingSpeechPlayer()
        preferences.configure(language: language.identifier)
        guard let voice = preferences.availableVoice(for: language.identifier) else {
            notice = tr("Aucune voix installée pour cette langue. Importe une piste audio.", "No installed voice for this language. Import an audio track.")
            return
        }
        let phrase = AVSpeechUtterance(string: narrationScript)
        phrase.voice = voice
        let requestedRate = AVSpeechUtteranceDefaultSpeechRate * Float(preferences.rateMultiplier) * Float(speedFactor)
        phrase.rate = min(AVSpeechUtteranceMaximumSpeechRate, max(AVSpeechUtteranceMinimumSpeechRate, requestedRate))
        player?.pause()
        let token = UUID()
        operation = token
        busy = true
        renderingVoice = true
        notice = ""
        voiceWriter.write(phrase) { result in
            guard operation == token, visible, phase == .active, owner.matchesCurrent() else {
                if case .success(let url) = result { try? FileManager.default.removeItem(at: url) }
                if operation == token { renderingVoice = false; busy = false }
                return
            }
            renderingVoice = false
            busy = false
            switch result {
            case .success(let url): addVoice(url, generated: true)
            case .failure:
                notice = tr("La voix choisie ne permet pas cet export. Essaie une autre voix ou importe une piste.", "This voice could not be exported. Try another voice or import a track.")
            }
        }
    }

    // A replacement may reuse narration.m4a while an older editor is still open.
    private struct TrackIdentity: Equatable {
        let inode: UInt64
        let size: Int
        init?(_ url: URL) {
            guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
                  attrs[.type] as? FileAttributeType == .typeRegular,
                  let number = attrs[.systemFileNumber] as? NSNumber,
                  let bytes = attrs[.size] as? NSNumber, bytes.intValue > 0 else { return nil }
            inode = number.uint64Value
            size = bytes.intValue
        }
    }
    @State private var trackIdentity: TrackIdentity?

    private func currentNarration(in directory: URL) throws -> URL? {
        let names = Set(try FileManager.default.contentsOfDirectory(atPath: directory.path))
        let matches = Self.voiceTypes.map { "narration." + $0 }.filter { names.contains($0) }
        guard matches.count <= 1 else { throw NativeWorkspace.Rejection.changed }
        return matches.first.map { directory.appendingPathComponent($0) }
    }

    private func narrationMatchesDisk() -> Bool {
        guard projectID != nil else { return voiceTrack == nil }
        guard let folder else { return false }
        do {
            guard try currentNarration(in: folder) == voiceTrack else { return false }
            guard let voiceTrack else { return true }
            guard let trackIdentity else { return false }
            return TrackIdentity(voiceTrack) == trackIdentity
        } catch { return false }
    }

    private func canUseNarration(_ url: URL) -> Bool {
        guard !busy, visible, !failedLoad, owner.matchesCurrent(), let folder,
              url.isFileURL, url == voiceTrack,
              url.deletingLastPathComponent().standardizedFileURL.path == folder.standardizedFileURL.path,
              let trackIdentity else { return false }
        return TrackIdentity(url) == trackIdentity
    }

    private var voiceControls: some View {
        Section(tr("Narration du montage", "Assembly narration")) {
            if let voiceTrack {
                Label(voiceTrack.lastPathComponent, systemImage: "waveform")
                if !clips.isEmpty {
                    let volume = tr("Volume de la narration", "Narration volume")
                    Text(volume + " · " + narrationGain.formatted(.percent)).font(.caption.monospacedDigit())
                    Slider(value: Binding(get: { narrationGain }, set: { value in
                        guard !busy, owner.matchesCurrent() else { return }
                        narrationGain = value
                        discardOutput()
                    }), in: 0...1, step: 0.05)
                    .accessibilityLabel(volume)
                    .accessibilityValue(narrationGain.formatted(.percent))
                    .disabled(busy || failedLoad)
                }
                if canUseNarration(voiceTrack) {
                    Button {
                        guard phase == .active, canUseNarration(voiceTrack) else { return }
                        player?.pause()
                        narrationPreview = voiceTrack
                    } label: {
                        Label(tr("Écouter la narration complète", "Preview full narration"), systemImage: "headphones")
                    }
                    .disabled(!QLPreviewController.canPreview(voiceTrack as NSURL))
                    ShareLink(item: voiceTrack) {
                        Label(tr("Partager la narration complète", "Share full narration"), systemImage: "square.and.arrow.up")
                    }
                }
                Text(tr("La piste reste fixe. Après une modification de texte ou d’ordre, réécoute-la et recrée-la si nécessaire.", "This track stays fixed. After text edits or reordering, listen again and recreate it if needed.")).font(.footnote)
                Text(tr("La voix commence à zéro et s’arrête au plus tard à la fin du montage. Coupe le son des clips si nécessaire.", "Voice starts at zero and stops by the end of the timeline. Mute clip sound if needed.")).font(.footnote)
                Button(tr("Retirer la narration", "Remove narration"), role: .destructive) {
                    guard owner.matchesCurrent(), !busy, let folder, voiceTrack.deletingLastPathComponent().standardizedFileURL.path == folder.standardizedFileURL.path else { return }
                    do {
                        guard canUseNarration(voiceTrack), narrationMatchesDisk() else {
                            notice = narrationConflict
                            return
                        }
                        guard persist() else { return }
                        try FileManager.default.removeItem(at: voiceTrack)
                        trackIdentity = nil
                        self.voiceTrack = nil
                        discardOutput()
                    } catch { notice = tr("Impossible de retirer la piste.", "Cannot remove track.") }
                }.disabled(busy)
            } else {
                if renderingVoice {
                    ProgressView(tr("Création de la voix…", "Rendering narration…"))
                    Button(tr("Annuler la voix", "Cancel narration"), role: .cancel) { stopNarrationRender() }
                } else if !cues.isEmpty {
                    DisclosureGroup(tr("Texte de la voix off", "Voiceover script")) {
                        Text(verbatim: narrationScript).textSelection(.enabled).privacySensitive()
                        ShareLink(item: narrationScript) {
                            Label(tr("Partager le texte", "Share script"), systemImage: "square.and.arrow.up")
                        }
                    }
                    Picker(tr("Débit relatif à la veille", "Speed relative to briefing"), selection: $speedFactor) {
                        ForEach(Self.narrationRates, id: \.self) { factor in
                            Text(factor.formatted(.percent)).tag(factor)
                        }
                    }.disabled(busy)
                    Button { renderNarration() } label: {
                        Label(tr("Lire les sous-titres en voix off", "Create voiceover from captions"), systemImage: "waveform")
                    }.disabled(busy || failedLoad || folder == nil)
                    Text(tr("Lecture continue dans l’ordre du montage avec la voix de la veille et le débit choisi. Les pauses entre clips ne sont pas reproduites.", "Continuous reading in timeline order using your briefing voice and the selected speed. Gaps between clips are not reproduced.")).font(.footnote)
                }
                Button { choosingVoice = true; picking = true } label: {
                    Label(tr("Ajouter une voix depuis Fichiers", "Add voice from Files"), systemImage: "mic")
                }.disabled(busy || failedLoad || folder == nil)
                Text(tr("Dans Studio Voix, exporte la narration dans Fichiers puis choisis-la ici. CAF, M4A, WAV, MP3 ou AIFF, 50 Mo maximum.", "Export narration from Voice Studio to Files, then select it here. CAF, M4A, WAV, MP3 or AIFF, up to 50 MB.")).font(.footnote)
            }
        }
    }

    @MainActor private func addVoice(_ url: URL, generated: Bool = false) {
        let ext = url.pathExtension.lowercased()
        guard !busy, owner.matchesCurrent(), let folder, voiceTrack == nil, !failedLoad else { return }
        guard Self.voiceTypes.contains(ext) else {
            notice = tr("Format audio incompatible.", "Unsupported audio format.")
            return
        }
        let token = UUID()
        operation = token; busy = true; notice = ""
        let destination = folder.appendingPathComponent("narration." + ext)
        let staging = folder.appendingPathComponent(UUID().uuidString + "." + ext)
        Task { @MainActor in
            defer {
                if generated { try? FileManager.default.removeItem(at: url) }
                try? FileManager.default.removeItem(at: staging)
                if operation == token { busy = false }
            }
            do {
                try await Task.detached(priority: .userInitiated) {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let info = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
                    guard info.isRegularFile == true, info.isSymbolicLink != true, let count = info.fileSize,
                          (1...52_428_800).contains(count) else { throw CocoaError(.fileReadTooLarge) }
                    try FileManager.default.copyItem(at: url, to: staging)
                    try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: staging.path)
                    guard try staging.resourceValues(forKeys: [.fileSizeKey]).fileSize == count else { throw CocoaError(.fileReadCorruptFile) }
                }.value
                let asset = AVURLAsset(url: staging)
                guard let track = try await asset.loadTracks(withMediaType: .audio).first else { throw CocoaError(.fileReadCorruptFile) }
                let range = try await track.load(.timeRange)
                guard range.duration.seconds.isFinite, range.duration.seconds > 0 else { throw CocoaError(.fileReadCorruptFile) }
                guard operation == token, visible, owner.matchesCurrent() else { return }
                guard persist(), !Self.voiceTypes.contains(where: {
                    FileManager.default.fileExists(atPath: folder.appendingPathComponent("narration." + $0).path)
                }) else { throw CocoaError(.fileWriteFileExists) }
                guard let identity = TrackIdentity(staging), narrationMatchesDisk() else { throw NativeWorkspace.Rejection.changed }
                try FileManager.default.moveItem(at: staging, to: destination)
                trackIdentity = identity
                voiceTrack = destination
                discardOutput()
                if !clips.isEmpty && range.duration.seconds > clips.reduce(0.0, { $0 + $1.selectedSeconds }) {
                    notice = tr("La voix dépasse la vidéo. La fin sera coupée à l’export.", "Voiceover exceeds the video. Its end will be trimmed on export.")
                }
            } catch {
                if operation == token { notice = tr("Piste illisible, trop volumineuse ou déjà présente.", "Track unreadable, too large or already present.") }
            }
        }
    }
    @State private var owner = NativeAccountLoadToken()
    @Environment(\.scenePhase) private var phase

    static func projectFolder(_ id: UUID) throws -> URL {
        try NativeAccounts.personalFolder("VEKAID-Local")
            .appendingPathComponent("assembly-" + id.uuidString, isDirectory: true)
    }

    private struct Entry: Codable {
        let id: UUID
        let filename: String
        let title: String
        let seconds: Double
        let bytes: Int
        let start: Double
        let end: Double
        let muted: Bool
        let gain: Double?
        let shot: UUID?
        let subtitle: String
        // First entry carries project audio settings. Legacy timelines omit both keys.
        let narrationGain: Double?
        let narrationRate: Double?
    }

    private func manifest(_ directory: URL) throws -> Data? {
        let file = directory.appendingPathComponent("timeline.json")
        do {
            let bytes = try NativeWorkspace.boundedRead(file)
            guard bytes.count <= 256_000 else { throw CocoaError(.fileReadTooLarge) }
            return bytes
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return nil
        }
    }

    private func restoreProject() {
        guard let projectID, !opened, owner.matchesCurrent() else { return }
        opened = true
        do {
            let directory = try Self.projectFolder(projectID)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            folder = directory
            voiceTrack = try currentNarration(in: directory)
            if let voiceTrack {
                guard let identity = TrackIdentity(voiceTrack) else { throw CocoaError(.fileReadCorruptFile) }
                trackIdentity = identity
            }
            guard let data = try manifest(directory) else { return }
            let items = try JSONDecoder().decode([Entry].self, from: data)
            guard items.count <= clipLimit, Set(items.map(\.id)).count == items.count,
                  Set(items.map(\.filename)).count == items.count,
                  Set(items.compactMap(\.shot)).count == items.count else { throw CocoaError(.fileReadCorruptFile) }
            let restored = try items.map { item -> Clip in
                let url = directory.appendingPathComponent(item.filename)
                guard ["mov", "mp4", "m4v"].contains(url.pathExtension),
                      item.filename == item.id.uuidString + "." + url.pathExtension,
                      item.seconds.isFinite, item.seconds > 0, item.seconds <= 600,
                      item.start >= 0, item.end <= 1, item.end > item.start,
                      (1...209_715_200).contains(item.bytes),
                      item.subtitle.count <= 1000 else { throw CocoaError(.fileReadCorruptFile) }
                let info = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
                guard info.isRegularFile == true, info.isSymbolicLink != true, info.fileSize == item.bytes else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                return Clip(id: item.id, url: url, title: item.title, seconds: item.seconds, bytes: item.bytes,
                            startFraction: item.start, endFraction: item.end, muted: item.muted, gain: min(1, max(0, item.gain ?? 1)),
                            shot: item.shot, subtitle: item.subtitle)
            }
            guard restored.reduce(0, { $0 + $1.bytes }) <= 524_288_000,
                  restored.reduce(0.0, { $0 + $1.seconds }) <= 600 else { throw CocoaError(.fileReadTooLarge) }
            narrationGain = min(1, max(0, items.first?.narrationGain ?? 1))
            if let rate = items.first?.narrationRate, Self.narrationRates.contains(rate) {
                speedFactor = rate
            }
            previousManifest = data
            clips = restored
        } catch {
            failedLoad = true
            notice = tr("Montage indisponible. Les médias existants restent intacts. Vérifie le stockage et rouvre le projet.", "Assembly unavailable. Existing media are untouched. Check storage and reopen the project.")
        }
    }

    @discardableResult private func persist() -> Bool {
        guard let projectID else { return true }
        guard !failedLoad, let folder, owner.matchesCurrent() else { return false }
        do {
            guard try Self.projectFolder(projectID) == folder, try manifest(folder) == previousManifest else {
                throw NativeWorkspace.Rejection.changed
            }
            let items = clips.enumerated().map { index, c in
                Entry(id: c.id, filename: c.url.lastPathComponent, title: c.title, seconds: c.seconds, bytes: c.bytes,
                      start: c.startFraction, end: c.endFraction, muted: c.muted, gain: c.gain, shot: c.shot, subtitle: c.subtitle,
                      narrationGain: index == 0 ? narrationGain : nil, narrationRate: index == 0 ? speedFactor : nil)
            }
            let data = try JSONEncoder().encode(items)
            guard data.count <= 256_000 else { throw CocoaError(.fileWriteUnknown) }
            if data != previousManifest {
                notice = ""
                try data.write(to: folder.appendingPathComponent("timeline.json"), options: [.atomic, .completeFileProtection])
                previousManifest = data
            }
            return true
        } catch {
            notice = tr("Modifications non enregistrées. Vérifie l’espace libre ou rouvre le projet en cas de conflit.", "Changes not saved. Check free space or reopen the project if it changed elsewhere.")
            return false
        }
    }

    @State private var playbackStarts: [UUID: CMTime] = [:]
    @State private var playbackCaptions: [NativeStudioCaption] = []

    private func captionLine(_ clip: Clip) -> String {
        clip.subtitle.split(whereSeparator: { $0.isNewline }).joined(separator: " ").trimmingCharacters(in: .whitespaces)
    }

    private var cues: [NativeStudioCaption] {
        var offset = 0.0
        return clips.compactMap { clip in
            defer { offset += clip.selectedSeconds }
            let line = captionLine(clip)
            guard !line.isEmpty else { return nil }
            return NativeStudioCaption(start: offset, end: offset + clip.selectedSeconds, text: line)
        }
    }

    private var clipLimit: Int { projectID == nil ? 6 : 40 }
    @State private var confirmPartial = false
    @State private var confirmVoiceCut = false
    @State private var voiceOverrun = 0.0
    @State private var captionTarget: UUID?

    @ViewBuilder private func shotDetail(_ clip: Clip, id: UUID) -> some View {
        if let shot = plan.first(where: { $0.id == id }) {
            Text(shot.visual).font(.caption)
            if !shot.dialogue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               shot.dialogue != clip.subtitle {
                Button {
                    captionTarget = clip.id
                } label: {
                    Label(tr("Reprendre le texte du plan", "Use storyboard text"), systemImage: "text.badge.plus")
                }
                .buttonStyle(.borderless)
                .disabled(busy || failedLoad)
                .confirmationDialog(tr("Remplacer ce sous-titre ?", "Replace this caption?"),
                                    isPresented: Binding(get: { captionTarget == clip.id },
                                                         set: { if !$0 && captionTarget == clip.id { captionTarget = nil } }),
                                    titleVisibility: .visible) {
                    Button(tr("Remplacer le sous-titre", "Replace caption")) {
                        guard !busy, owner.matchesCurrent(),
                              let index = clips.firstIndex(where: { $0.id == clip.id && $0.shot == id }) else { return }
                        let previous = clips[index].subtitle
                        clips[index].subtitle = shot.dialogue
                        if persist() { discardOutput() } else { clips[index].subtitle = previous }
                    }
                    Button(tr("Conserver ma version", "Keep my version"), role: .cancel) {}
                } message: { Text(verbatim: shot.dialogue) }
            }
        } else {
            Label(tr("Plan retiré du storyboard", "Shot removed from storyboard"), systemImage: "exclamationmark.triangle")
                .font(.caption)
        }
    }
    private var missingShots: Int {
        let linked = Set(clips.compactMap(\.shot))
        return plan.filter { !linked.contains($0.id) }.count
    }
    private var orphanedClips: Int {
        let ids = Set(plan.map(\.id))
        return clips.filter { clip in clip.shot.map { !ids.contains($0) } ?? false }.count
    }
    private var storyboardOrder: [Clip] {
        let known = plan.compactMap { shot in clips.first { $0.shot == shot.id } }
        let included = Set(known.map(\.id))
        return known + clips.filter { !included.contains($0.id) }
    }
    private var planSummary: String {
        tr("Plans sans vidéo : \(missingShots) · Clips hors plan : \(orphanedClips)",
           "Shots without video: \(missingShots) · Unlinked clips: \(orphanedClips)")
    }

    private var scenePicker: some View {
        Section(tr("Plans du storyboard", "Storyboard shots")) {
            Text(tr("Associe une vidéo à chaque plan choisi. La durée prévue ajuste la coupe initiale. La narration devient un sous-titre modifiable. Le montage conserve son propre ordre.", "Attach a video to each chosen shot. Planned duration sets the initial trim. Narration becomes an editable subtitle. The timeline keeps its own order."))
                .font(.footnote)
            Text(planSummary).font(.footnote.weight(.medium))
            if storyboardOrder != clips {
                Button(tr("Suivre l’ordre du storyboard", "Use storyboard order")) {
                    let before = clips
                    clips = storyboardOrder
                    if persist() { discardOutput() } else { clips = before }
                }.disabled(busy || failedLoad)
                if orphanedClips > 0 {
                    Text(tr("Les clips hors plan resteront à la fin, dans leur ordre actuel.", "Unlinked clips will stay at the end in their current order.")).font(.footnote)
                }
            }
            ForEach(Array(plan.enumerated()), id: \.element.id) { index, shot in
                let linked = clips.contains { $0.shot == shot.id }
                Button {
                    choosingVoice = false
                    selectedShot = shot.id
                    chooseSource = true
                } label: {
                    VStack(alignment: .leading) {
                        Label("\(index + 1) · \(shot.seconds) s · " + shot.visual, systemImage: linked ? "checkmark.circle" : "film")
                        if !shot.sound.isEmpty { Text(shot.sound).font(.caption) }
                    }
                }.disabled(linked || busy || failedLoad || clips.count >= clipLimit || folder == nil)
            }
        }
    }

    @ViewBuilder private func playback(_ current: AVPlayer) -> some View {
        VStack(spacing: 3) {
            VideoPlayer(player: current).frame(height: 180)
            TimelineView(.periodic(from: .now, by: 0.2)) { _ in
                let time = current.currentTime().seconds
                let line = playbackCaptions.first { $0.start <= time && time < $0.end }?.text ?? ""
                Text(String(format: "%.1f s", time.isFinite ? time : 0) + "  " + line)
                    .font(.caption.monospacedDigit()).lineLimit(2).frame(maxWidth: .infinity, minHeight: 34)
            }
        }.background(.regularMaterial)
    }

    private struct Clip: Identifiable, Equatable {
        let id: UUID
        let url: URL
        let title: String
        let seconds: Double
        let bytes: Int
        var startFraction: Double = 0
        var endFraction: Double = 1
        var muted = false
        var gain = 1.0
        var shot: UUID? = nil
        var subtitle = ""

        var selectedSeconds: Double { seconds * (endFraction - startFraction) }
        var minimumFraction: Double { min(1, 0.1 / seconds) }
    }
    @State private var clips: [Clip] = []
    @State private var picking = false
    @State private var busy = false
    @State private var output: URL?
    @State private var player: AVPlayer?
    @State private var notice = ""
    @State private var session: AVAssetExportSession?
    @State private var visible = true
    @State private var operation = UUID()
    private var fr: Bool { language.identifier == "fr" }
    private static let editingLabels: [String: [String: String]] = [
        "de": [
            "Narration volume": "Lautstärke der Sprachspur",
            "Preview full narration": "Gesamte Sprachspur vorhören",
            "Share full narration": "Gesamte Sprachspur teilen",
            "Voiceover script": "Sprechtext",
            "Share script": "Text teilen",
            "Speed relative to briefing": "Sprechtempo relativ zum Briefing",
            "Remove narration": "Sprachspur entfernen",
            "Add video": "Video hinzufügen",
            "Files": "Dateien",
            "Cancel": "Abbrechen",
            "Save assembly": "Schnitt speichern",
            "Preview assembly": "Vorschau",
            "Cancel export": "Export abbrechen",
            "Share MP4 and SRT": "MP4 und SRT teilen",
            "Share MP4": "MP4 teilen",
            "Share SRT": "SRT teilen",
            "Return to editing": "Zurück zum Schnitt",
        ],
        "es": [
            "Narration volume": "Volumen de la narración",
            "Preview full narration": "Escuchar la narración completa",
            "Share full narration": "Compartir la narración completa",
            "Voiceover script": "Guion de voz en off",
            "Share script": "Compartir guion",
            "Speed relative to briefing": "Velocidad respecto al resumen",
            "Remove narration": "Eliminar narración",
            "Add video": "Añadir vídeo",
            "Files": "Archivos",
            "Cancel": "Cancelar",
            "Save assembly": "Guardar montaje",
            "Preview assembly": "Previsualizar montaje",
            "Cancel export": "Cancelar exportación",
            "Share MP4 and SRT": "Compartir MP4 y SRT",
            "Share MP4": "Compartir MP4",
            "Share SRT": "Compartir SRT",
            "Return to editing": "Volver a editar",
        ],
        "it": [
            "Narration volume": "Volume della narrazione",
            "Preview full narration": "Ascolta tutta la narrazione",
            "Share full narration": "Condividi tutta la narrazione",
            "Voiceover script": "Testo della voce fuori campo",
            "Share script": "Condividi testo",
            "Speed relative to briefing": "Velocità rispetto al riepilogo",
            "Remove narration": "Rimuovi narrazione",
            "Add video": "Aggiungi video",
            "Files": "File",
            "Cancel": "Annulla",
            "Save assembly": "Salva montaggio",
            "Preview assembly": "Anteprima montaggio",
            "Cancel export": "Annulla esportazione",
            "Share MP4 and SRT": "Condividi MP4 e SRT",
            "Share MP4": "Condividi MP4",
            "Share SRT": "Condividi SRT",
            "Return to editing": "Torna al montaggio",
        ],
        "pt": [
            "Narration volume": "Volume da narração",
            "Preview full narration": "Ouvir a narração completa",
            "Share full narration": "Partilhar a narração completa",
            "Voiceover script": "Texto da narração",
            "Share script": "Partilhar texto",
            "Speed relative to briefing": "Velocidade em relação ao resumo",
            "Remove narration": "Remover narração",
            "Add video": "Adicionar vídeo",
            "Files": "Arquivos",
            "Cancel": "Cancelar",
            "Save assembly": "Salvar montagem",
            "Preview assembly": "Pré-visualizar montagem",
            "Cancel export": "Cancelar exportação",
            "Share MP4 and SRT": "Compartilhar MP4 e SRT",
            "Share MP4": "Compartilhar MP4",
            "Share SRT": "Compartilhar SRT",
            "Return to editing": "Voltar à edição",
        ],
        "nl": [
            "Narration volume": "Volume van de voice-over",
            "Preview full narration": "Volledige voice-over beluisteren",
            "Share full narration": "Volledige voice-over delen",
            "Voiceover script": "Tekst van de voice-over",
            "Share script": "Tekst delen",
            "Speed relative to briefing": "Snelheid ten opzichte van de briefing",
            "Remove narration": "Voice-over verwijderen",
            "Add video": "Video toevoegen",
            "Files": "Bestanden",
            "Cancel": "Annuleren",
            "Save assembly": "Montage opslaan",
            "Preview assembly": "Voorbeeld bekijken",
            "Cancel export": "Export annuleren",
            "Share MP4 and SRT": "MP4 en SRT delen",
            "Share MP4": "MP4 delen",
            "Share SRT": "SRT delen",
            "Return to editing": "Terug naar bewerken",
        ],
        "ar": [
            "Narration volume": "مستوى صوت التعليق",
            "Preview full narration": "استمع إلى التعليق الصوتي كاملًا",
            "Share full narration": "مشاركة التعليق الصوتي كاملًا",
            "Voiceover script": "نص التعليق الصوتي",
            "Share script": "مشاركة النص",
            "Speed relative to briefing": "السرعة مقارنة بالموجز",
            "Remove narration": "إزالة التعليق الصوتي",
            "Add video": "إضافة فيديو",
            "Files": "الملفات",
            "Cancel": "إلغاء",
            "Save assembly": "حفظ المونتاج",
            "Preview assembly": "معاينة المونتاج",
            "Cancel export": "إلغاء التصدير",
            "Share MP4 and SRT": "مشاركة MP4 وSRT",
            "Share MP4": "مشاركة MP4",
            "Share SRT": "مشاركة SRT",
            "Return to editing": "العودة إلى التحرير",
        ],
        "hi": [
            "Narration volume": "वॉइसओवर की आवाज़",
            "Preview full narration": "पूरा वॉइसओवर सुनें",
            "Share full narration": "पूरा वॉइसओवर साझा करें",
            "Voiceover script": "वॉइसओवर स्क्रिप्ट",
            "Share script": "स्क्रिप्ट साझा करें",
            "Speed relative to briefing": "ब्रीफ़िंग की तुलना में गति",
            "Remove narration": "वॉइसओवर हटाएँ",
            "Add video": "वीडियो जोड़ें",
            "Files": "फ़ाइलें",
            "Cancel": "रद्द करें",
            "Save assembly": "संपादन सहेजें",
            "Preview assembly": "पूर्वावलोकन देखें",
            "Cancel export": "निर्यात रद्द करें",
            "Share MP4 and SRT": "MP4 और SRT साझा करें",
            "Share MP4": "MP4 साझा करें",
            "Share SRT": "SRT साझा करें",
            "Return to editing": "संपादन पर लौटें",
        ],
        "ru": [
            "Narration volume": "Громкость озвучки",
            "Preview full narration": "Прослушать всю озвучку",
            "Share full narration": "Поделиться всей озвучкой",
            "Voiceover script": "Текст озвучки",
            "Share script": "Поделиться текстом",
            "Speed relative to briefing": "Скорость относительно сводки",
            "Remove narration": "Удалить озвучку",
            "Add video": "Добавить видео",
            "Files": "Файлы",
            "Cancel": "Отмена",
            "Save assembly": "Сохранить монтаж",
            "Preview assembly": "Предпросмотр",
            "Cancel export": "Отменить экспорт",
            "Share MP4 and SRT": "Поделиться MP4 и SRT",
            "Share MP4": "Поделиться MP4",
            "Share SRT": "Поделиться SRT",
            "Return to editing": "Вернуться к монтажу",
        ],
        "ja": [
            "Narration volume": "ナレーションの音量",
            "Preview full narration": "ナレーション全体を試聴",
            "Share full narration": "ナレーション全体を共有",
            "Voiceover script": "ナレーション原稿",
            "Share script": "原稿を共有",
            "Speed relative to briefing": "ニュース要約に対する読み上げ速度",
            "Remove narration": "ナレーションを削除",
            "Add video": "動画を追加",
            "Files": "ファイル",
            "Cancel": "キャンセル",
            "Save assembly": "編集内容を保存",
            "Preview assembly": "プレビュー",
            "Cancel export": "書き出しを中止",
            "Share MP4 and SRT": "MP4とSRTを共有",
            "Share MP4": "MP4を共有",
            "Share SRT": "SRTを共有",
            "Return to editing": "編集に戻る",
        ],
        "ko": [
            "Narration volume": "내레이션 음량",
            "Preview full narration": "전체 내레이션 듣기",
            "Share full narration": "전체 내레이션 공유",
            "Voiceover script": "내레이션 대본",
            "Share script": "대본 공유",
            "Speed relative to briefing": "브리핑 대비 재생 속도",
            "Remove narration": "내레이션 삭제",
            "Add video": "동영상 추가",
            "Files": "파일",
            "Cancel": "취소",
            "Save assembly": "편집 내용 저장",
            "Preview assembly": "미리 보기",
            "Cancel export": "내보내기 취소",
            "Share MP4 and SRT": "MP4 및 SRT 공유",
            "Share MP4": "MP4 공유",
            "Share SRT": "SRT 공유",
            "Return to editing": "편집으로 돌아가기",
        ],
        "tr": [
            "Narration volume": "Seslendirme düzeyi",
            "Preview full narration": "Seslendirmenin tamamını dinle",
            "Share full narration": "Seslendirmenin tamamını paylaş",
            "Voiceover script": "Seslendirme metni",
            "Share script": "Metni paylaş",
            "Speed relative to briefing": "Bültene göre okuma hızı",
            "Remove narration": "Seslendirmeyi kaldır",
            "Add video": "Video ekle",
            "Files": "Dosyalar",
            "Cancel": "İptal",
            "Save assembly": "Montajı kaydet",
            "Preview assembly": "Montajı önizle",
            "Cancel export": "Dışa aktarmayı iptal et",
            "Share MP4 and SRT": "MP4 ve SRT paylaş",
            "Share MP4": "MP4 paylaş",
            "Share SRT": "SRT paylaş",
            "Return to editing": "Düzenlemeye dön",
        ],
        "vi": [
            "Narration volume": "Âm lượng lời thuyết minh",
            "Preview full narration": "Nghe toàn bộ lời thuyết minh",
            "Share full narration": "Chia sẻ toàn bộ lời thuyết minh",
            "Voiceover script": "Kịch bản thuyết minh",
            "Share script": "Chia sẻ kịch bản",
            "Speed relative to briefing": "Tốc độ so với bản tin",
            "Remove narration": "Xóa lời thuyết minh",
            "Add video": "Thêm video",
            "Files": "Tệp",
            "Cancel": "Hủy",
            "Save assembly": "Lưu bản dựng",
            "Preview assembly": "Xem trước bản dựng",
            "Cancel export": "Hủy xuất",
            "Share MP4 and SRT": "Chia sẻ MP4 và SRT",
            "Share MP4": "Chia sẻ MP4",
            "Share SRT": "Chia sẻ SRT",
            "Return to editing": "Quay lại chỉnh sửa",
        ],
        "id": [
            "Narration volume": "Volume narasi",
            "Preview full narration": "Dengarkan seluruh narasi",
            "Share full narration": "Bagikan seluruh narasi",
            "Voiceover script": "Naskah narasi",
            "Share script": "Bagikan naskah",
            "Speed relative to briefing": "Kecepatan relatif terhadap ringkasan berita",
            "Remove narration": "Hapus narasi",
            "Add video": "Tambahkan video",
            "Files": "File",
            "Cancel": "Batal",
            "Save assembly": "Simpan suntingan",
            "Preview assembly": "Pratinjau video",
            "Cancel export": "Batalkan ekspor",
            "Share MP4 and SRT": "Bagikan MP4 dan SRT",
            "Share MP4": "Bagikan MP4",
            "Share SRT": "Bagikan SRT",
            "Return to editing": "Kembali mengedit",
        ],
        "zh-Hans": [
            "Narration volume": "旁白音量",
            "Preview full narration": "试听完整旁白",
            "Share full narration": "分享完整旁白",
            "Voiceover script": "旁白文稿",
            "Share script": "分享文稿",
            "Speed relative to briefing": "相对于简报的语速",
            "Remove narration": "移除旁白",
            "Add video": "添加视频",
            "Files": "文件",
            "Cancel": "取消",
            "Save assembly": "保存剪辑",
            "Preview assembly": "预览剪辑",
            "Cancel export": "取消导出",
            "Share MP4 and SRT": "分享 MP4 和 SRT",
            "Share MP4": "分享 MP4",
            "Share SRT": "分享 SRT",
            "Return to editing": "返回编辑",
        ],
    ]
    private func tr(_ a: String, _ b: String) -> String {
        if fr { return a }
        return Self.editingLabels[language.identifier]?[b] ?? b
    }
    private var totalBytes: Int { clips.reduce(0) { $0 + $1.bytes } }

    private func volumeControl(_ clip: Clip) -> some View {
        let label = tr("Son du clip", "Clip audio")
        return VStack(alignment: .leading) {
            Text("\(label) · \(Int((clip.gain * 100).rounded())) %").font(.caption.monospacedDigit())
            Slider(value: Binding(get: { clips.first(where: { $0.id == clip.id })?.gain ?? clip.gain },
                                  set: { value in
                guard !busy, let index = clips.firstIndex(where: { $0.id == clip.id }) else { return }
                clips[index].gain = value
                discardOutput()
            }), in: 0...1, step: 0.05)
            .accessibilityLabel(label)
        }.disabled(busy)
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Montage local", "Local assembly")).font(.title2.bold())
                if projectID == nil {
                    Text(tr("Montage rapide temporaire. Ajoute les clips, vérifie le résultat puis exporte avant de quitter. Pour reprendre plus tard, pars d’un storyboard enregistré.",
                            "Quick edits are temporary. Add clips, preview and export before leaving. Start from a saved storyboard to resume later."))
                } else {
                    Text(tr("Choisis un plan pour lui associer une vidéo. Règle la coupe, le son et les sous-titres, puis prévisualise. Le projet conserve tes modifications sur cet appareil.",
                            "Select a shot to attach a video. Adjust the trim, audio and captions, then preview. Project edits are stored on this device."))
                }
                Text(tr("Jusqu’à \(clipLimit) vidéos de même résolution et orientation. 200 Mo par clip, 500 Mo et 10 min au total avant découpe. Les fichiers restent sur l’appareil.", "Up to \(clipLimit) videos at matching resolution and orientation. 200 MB each, 500 MB and 10 minutes total before trimming. Files stay on this device.")).font(.footnote).foregroundStyle(.secondary)
                if projectID == nil {
                    Button { selectedShot = nil; choosingVoice = false; chooseSource = true } label: { Label(tr("Ajouter un clip", "Add clip"), systemImage: "plus.circle") }
                        .disabled(busy || clips.count >= clipLimit)
                } else if !failedLoad && !clips.isEmpty {
                    Button(tr("Enregistrer le montage", "Save assembly")) {
                        if persist() { notice = tr("Montage enregistré sur cet appareil.", "Assembly saved on this device.") }
                    }.disabled(busy)
                }
                if busy { ProgressView() }
                if !notice.isEmpty { Text(notice).font(.footnote) }
            }
            if projectID != nil { scenePicker; voiceControls }
            Section(tr("Ordre du montage", "Assembly order")) {
                ForEach(Array(clips.enumerated()), id: \.element.id) { index, clip in
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(index + 1). " + clip.title).font(.headline)
                        Text(String(format: "%.2f s / %.2f s", clip.selectedSeconds, clip.seconds)).font(.caption)
                        if let player {
                            Button {
                                guard let boundary = playbackStarts[clip.id] else { return }
                                player.seek(to: boundary,
                                            toleranceBefore: .zero, toleranceAfter: .zero)
                            } label: {
                                Label(tr("Aller au début du clip", "Jump to clip start"), systemImage: "backward.end")
                            }.buttonStyle(.borderless)
                        }
                        if let shotID = clip.shot {
                            shotDetail(clip, id: shotID)
                        }
                        TextField(tr("Sous-titre de ce clip", "Caption for this clip"), text: Binding(
                            get: { clips.first(where: { $0.id == clip.id })?.subtitle ?? "" },
                            set: { value in
                                guard !busy, let i = clips.firstIndex(where: { $0.id == clip.id }) else { return }
                                clips[i].subtitle = String(value.prefix(1000))
                                discardOutput()
                            }), axis: .vertical).disabled(busy)
                        if clip.minimumFraction < 1 {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tr("Début", "Start") + ": " + String(format: "%.2f s", clip.seconds * clip.startFraction))
                                    .font(.caption)
                                Slider(value: Binding(get: { clips.first(where: { $0.id == clip.id })?.startFraction ?? clip.startFraction },
                                                      set: { updateTrim(clip.id, start: $0) }), in: 0...1)
                                    .accessibilityLabel(tr("Début du clip", "Clip start"))
                                Text(tr("Fin", "End") + ": " + String(format: "%.2f s", clip.seconds * clip.endFraction))
                                    .font(.caption)
                                Slider(value: Binding(get: { clips.first(where: { $0.id == clip.id })?.endFraction ?? clip.endFraction },
                                                      set: { updateTrim(clip.id, end: $0) }), in: 0...1)
                                    .accessibilityLabel(tr("Fin du clip", "Clip end"))
                                Button(tr("Rétablir la durée", "Reset duration")) { resetTrim(clip.id) }
                                    .buttonStyle(.borderless)
                            }
                            .disabled(busy)
                        }
                        Toggle(tr("Couper le son du clip", "Mute clip audio"), isOn: Binding(
                            get: { clips.first(where: { $0.id == clip.id })?.muted ?? clip.muted },
                            set: { value in
                                guard !busy, let current = clips.firstIndex(where: { $0.id == clip.id }) else { return }
                                clips[current].muted = value
                                discardOutput()
                            }))
                            .disabled(busy)
                        if !clip.muted { volumeControl(clip) }
                        HStack {
                            Button { clips.swapAt(index, index - 1); discardOutput() } label: { Image(systemName: "arrow.up") }
                                .disabled(busy || index == 0).accessibilityLabel(tr("Monter", "Move up"))
                            Button { clips.swapAt(index, index + 1); discardOutput() } label: { Image(systemName: "arrow.down") }
                                .disabled(busy || index == clips.count - 1).accessibilityLabel(tr("Descendre", "Move down"))
                            Spacer()
                            Button(role: .destructive) {
                                guard let i = clips.firstIndex(where: { $0.id == clip.id }) else { return }
                                let removed = clips.remove(at: i)
                                discardOutput()
                                if persist() { try? FileManager.default.removeItem(at: removed.url) }
                                else { clips.insert(removed, at: i) }
                            } label: { Image(systemName: "trash") }
                                .disabled(busy).accessibilityLabel(tr("Retirer", "Remove"))
                        }.buttonStyle(.borderless)
                    }
                }
                if !clips.isEmpty {
                    Text(tr("Durée du montage", "Assembly duration") + ": " + String(format: "%.2f s", clips.reduce(0) { $0 + $1.selectedSeconds }))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button(tr("Prévisualiser le montage", "Preview assembly")) { assemble(preview: true) }.disabled(busy || clips.isEmpty)
                Button(tr("Assembler et exporter", "Assemble and export")) {
                    if projectID != nil && (missingShots > 0 || orphanedClips > 0) { confirmPartial = true }
                    else { assemble() }
                }.disabled(busy || clips.isEmpty)
                if !cues.isEmpty {
                    Text(tr("Sous-titres séparés au format SRT, sans incrustation dans le MP4.", "Separate SRT captions, not burned into the MP4.")).font(.footnote)
                }
                if session != nil {
                    Button(tr("Annuler l’export", "Cancel export")) { session?.cancelExport() }.disabled(session == nil)
                }
            }
            if let output {
                Section(tr("Résultat", "Output")) {
                    Text(outputDetails).font(.subheadline.monospacedDigit())
                    Text(tr("Pour conserver la vidéo, partage-la vers Fichiers avant de quitter ou de retoucher le montage.", "To keep the video, share it to Files before leaving or editing again.")).font(.footnote)
                    if let captionFile {
                        Text(tr("Garde le MP4 et le SRT dans le même dossier avec le même nom de base. Dans un lecteur compatible, sélectionne le SRT comme piste de sous-titres.", "Keep the MP4 and SRT together with matching base names. Select the SRT as the subtitle track in a compatible player.")).font(.footnote)
                        ShareLink(items: [output, captionFile], preview: { file in
                            SharePreview(Text(verbatim: file.lastPathComponent))
                        }) {
                            Label(tr("Partager le MP4 et le SRT", "Share MP4 and SRT"), systemImage: "square.and.arrow.up.on.square")
                        }
                        ShareLink(item: captionFile) { Label(tr("Partager le SRT", "Share SRT"), systemImage: "captions.bubble") }
                    }
                    ShareLink(item: output) { Label(tr("Partager le MP4", "Share MP4"), systemImage: "square.and.arrow.up") }
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let player, phase == .active { playback(player) }
        }
        .quickLookPreview($narrationPreview)
        .onChange(of: voiceTrack) { _ in narrationPreview = nil }
        .navigationTitle(tr("Assembler", "Assemble"))
        .confirmationDialog(tr("Exporter ce montage en l’état ?", "Export the current timeline?"), isPresented: $confirmPartial, titleVisibility: .visible) {
            Button(tr("Exporter les clips présents", "Export current clips")) { assemble() }
            Button(tr("Revenir au montage", "Return to editing"), role: .cancel) {}
        } message: { Text(planSummary) }
        .confirmationDialog(tr("La narration dépasse le montage", "Narration exceeds the timeline"), isPresented: $confirmVoiceCut, titleVisibility: .visible) {
            Button(tr("Exporter avec la voix coupée", "Export with trimmed narration")) {
                assemble(approvedOverrun: voiceOverrun)
            }
            Button(tr("Revenir au montage", "Return to editing"), role: .cancel) {}
        } message: {
            Text(String(format: tr("Les %.2f dernières secondes de voix seront coupées dans le MP4. Pour les garder, allonge le montage ou raccourcis la narration. Le fichier voix reste intact.", "The last %.2f seconds of narration will be omitted from the MP4. Extend the timeline or shorten the narration to keep the ending. The voice file stays intact."), voiceOverrun))
        }
        .confirmationDialog(tr("Ajouter une vidéo", "Add video"), isPresented: $chooseSource, titleVisibility: .visible) {
            Button("Photos") { showingPhotos = true }
            Button(tr("Fichiers", "Files")) { picking = true }
            Button(tr("Annuler", "Cancel"), role: .cancel) {}
        }
        .photosPicker(isPresented: $showingPhotos, selection: $photoMovie, matching: .videos, preferredItemEncoding: .current)
        .onChange(of: photoMovie) { if let item = $0 { loadPhotoMovie(item) } }
        .fileImporter(isPresented: $picking, allowedContentTypes: choosingVoice ? [.audio] : [.movie]) { result in
            switch result {
            case .success(let url):
                if choosingVoice { addVoice(url) } else { add(url) }
            case .failure(let error):
                if (error as NSError).code != NSUserCancelledError { notice = error.localizedDescription }
            }
        }
        .onAppear { visible = true; restoreProject() }
        .task(id: [narrationGain, speedFactor]) {
            guard projectID != nil, opened, !failedLoad, !clips.isEmpty else { return }
            do { try await Task.sleep(nanoseconds: 450_000_000) } catch { return }
            if !Task.isCancelled { persist() }
        }
        .task(id: clips) {
            guard projectID != nil, opened, !failedLoad, !clips.isEmpty else { return }
            do { try await Task.sleep(nanoseconds: 450_000_000) } catch { return }
            if !Task.isCancelled { persist() }
        }
        .onChange(of: phase) { value in
            if value == .background { narrationPreview = nil }
            if value != .active { stopNarrationRender(); player?.pause(); persist() }
        }
        .onDisappear {
            stopNarrationRender()
            photoMovie = nil
            visible = false; operation = UUID(); session?.cancelExport(); session = nil; busy = false
            discardOutput()
            if projectID != nil { persist() }
            else {
                for clip in clips { try? FileManager.default.removeItem(at: clip.url) }
                clips.removeAll()
            }
        }
    }

    @MainActor private func add(_ original: URL, temporary: Bool = false) {
        guard !busy, clips.count < clipLimit, owner.matchesCurrent(), !failedLoad else { return }
        let shot = plan.first { $0.id == selectedShot }
        if projectID != nil && (shot == nil || folder == nil || clips.contains(where: { $0.shot == selectedShot })) { return }
        let clipID = UUID()
        busy = true; notice = ""
        let token = UUID(); operation = token
        Task { @MainActor in
            defer { if temporary { try? FileManager.default.removeItem(at: original) } }
            let suffix = original.pathExtension.lowercased()
            let local = (folder ?? FileManager.default.temporaryDirectory).appendingPathComponent(clipID.uuidString).appendingPathExtension(["mov", "mp4", "m4v"].contains(suffix) ? suffix : "mov")
            do {
                let access = original.startAccessingSecurityScopedResource()
                defer { if access { original.stopAccessingSecurityScopedResource() } }
                let size = try original.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size > 0, size <= 200 * 1024 * 1024, totalBytes + size <= 500 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                try await Task.detached(priority: .userInitiated) {
                    try FileManager.default.copyItem(at: original, to: local)
                    try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: local.path)
                }.value
                guard try local.resourceValues(forKeys: [.fileSizeKey]).fileSize == size else { throw CocoaError(.fileReadCorruptFile) }
                let asset = AVURLAsset(url: local)
                let duration = try await asset.load(.duration)
                let tracks = try await asset.loadTracks(withMediaType: .video)
                guard let track = tracks.first else { throw CocoaError(.fileReadCorruptFile) }
                let range = try await track.load(.timeRange)
                guard duration.seconds.isFinite, range.duration.seconds.isFinite, range.duration.seconds > 0,
                      clips.reduce(range.duration.seconds, { $0 + $1.seconds }) <= 600 else { throw CocoaError(.fileReadCorruptFile) }
                guard visible, operation == token else { try? FileManager.default.removeItem(at: local); return }
                guard owner.matchesCurrent() else { throw CocoaError(.fileReadUnknown) }
                let length = range.duration.seconds
                let cut = min(1, Double(shot?.seconds ?? 600) / length)
                let clip = Clip(id: clipID, url: local, title: temporary ? tr("Vidéo de Photos", "Photos video") : original.lastPathComponent, seconds: length, bytes: size,
                                endFraction: cut, shot: shot?.id, subtitle: shot?.dialogue ?? "")
                clips.append(clip)
                if !persist() {
                    clips.removeAll { $0.id == clipID }
                    try? FileManager.default.removeItem(at: local)
                    busy = false
                    return
                }
                discardOutput()
            } catch {
                try? FileManager.default.removeItem(at: local)
                if operation == token { notice = tr("Clip illisible ou limite dépassée (500 Mo / 10 min).", "Unreadable clip or limit exceeded (500 MB / 10 min).") }
            }
            if operation == token { busy = false }
        }
    }

    @MainActor private func updateTrim(_ id: UUID, start: Double? = nil, end: Double? = nil) {
        guard !busy, let index = clips.firstIndex(where: { $0.id == id }) else { return }
        let minimum = clips[index].minimumFraction
        if let start, start.isFinite {
            clips[index].startFraction = max(0, min(start, clips[index].endFraction - minimum))
        }
        if let end, end.isFinite {
            clips[index].endFraction = min(1, max(end, clips[index].startFraction + minimum))
        }
        discardOutput()
    }

    @MainActor private func resetTrim(_ id: UUID) {
        guard !busy, let index = clips.firstIndex(where: { $0.id == id }) else { return }
        clips[index].startFraction = 0
        clips[index].endFraction = 1
        discardOutput()
    }

    @MainActor private func discardOutput() {
        player?.pause(); player = nil
        playbackStarts = [:]; playbackCaptions = []
        if let captionFile { try? FileManager.default.removeItem(at: captionFile) }
        captionFile = nil
        if let output { try? FileManager.default.removeItem(at: output) }
        output = nil
    }

    private var narrationConflict: String {
        tr("La piste a changé ou est indisponible. Rouvre le montage avant de continuer.", "The track changed or is unavailable. Reopen the assembly before continuing.")
    }

    @MainActor private func assemble(preview: Bool = false, approvedOverrun: Double? = nil) {
        guard !busy, !clips.isEmpty, owner.matchesCurrent(), persist() else { return }
        guard narrationMatchesDisk() else { notice = narrationConflict; return }
        busy = true; discardOutput(); notice = ""
        let token = UUID(); operation = token
        let selection = clips
        let voiceLevel = Float(narrationGain)
        let narration = voiceTrack
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-assembly-" + UUID().uuidString + ".mp4")
        Task { @MainActor in
            do {
                let composition = AVMutableComposition()
                guard let video = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
                      let audio = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw CocoaError(.fileWriteUnknown) }
                let levels = AVMutableAudioMixInputParameters(track: audio)
                var starts: [UUID: CMTime] = [:]
                var timedCaptions: [NativeStudioCaption] = []
                var cursor = CMTime.zero
                var geometry: CGSize?
                var orientation: CGAffineTransform?
                for clip in selection {
                    guard visible, operation == token else { return }
                    let asset = AVURLAsset(url: clip.url)
                    guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw CocoaError(.fileReadCorruptFile) }
                    let size = try await track.load(.naturalSize)
                    let transform = try await track.load(.preferredTransform)
                    guard visible, operation == token else { return }
                    if let geometry, let orientation, (geometry != size || orientation != transform) {
                        notice = tr("Les clips doivent avoir la même résolution et orientation.", "Clips must have matching resolution and orientation.")
                        busy = false; return
                    }
                    geometry = size; orientation = transform; video.preferredTransform = transform
                    let fullRange = try await track.load(.timeRange)
                    let start = CMTimeAdd(fullRange.start, CMTimeMultiplyByFloat64(fullRange.duration, multiplier: clip.startFraction))
                    let end = CMTimeMinimum(CMTimeRangeGetEnd(fullRange),
                                            CMTimeAdd(fullRange.start, CMTimeMultiplyByFloat64(fullRange.duration, multiplier: clip.endFraction)))
                    guard CMTimeCompare(end, start) > 0 else { throw CocoaError(.fileReadCorruptFile) }
                    let range = CMTimeRange(start: start, end: end)
                    try video.insertTimeRange(range, of: track, at: cursor)
                    if !clip.muted, let sound = try await asset.loadTracks(withMediaType: .audio).first {
                        let soundRange = try await sound.load(.timeRange)
                        let start = CMTimeMaximum(range.start, soundRange.start)
                        let end = CMTimeMinimum(CMTimeRangeGetEnd(range), CMTimeRangeGetEnd(soundRange))
                        if CMTimeCompare(end, start) > 0 {
                            let common = CMTimeRange(start: start, end: end)
                            let position = CMTimeAdd(cursor, CMTimeSubtract(start, range.start))
                            let audioEnd = CMTimeRangeGetEnd(audio.timeRange)
                            if CMTimeCompare(position, audioEnd) > 0 {
                                audio.insertEmptyTimeRange(CMTimeRange(start: audioEnd, end: position))
                            }
                            try audio.insertTimeRange(common, of: sound, at: position)
                            levels.setVolume(Float(clip.gain), at: position)
                        }
                    }
                    // Use the time ranges actually inserted, including the source timescale rounding.
                    starts[clip.id] = cursor
                    let next = CMTimeAdd(cursor, range.duration)
                    let line = captionLine(clip)
                    if !line.isEmpty {
                        timedCaptions.append(NativeStudioCaption(start: cursor.seconds, end: next.seconds, text: line))
                    }
                    cursor = next
                }
                guard visible, operation == token else { return }
                let mix = AVMutableAudioMix()
                if CMTimeCompare(audio.timeRange.duration, .zero) <= 0 {
                    composition.removeTrack(audio)
                } else {
                    mix.inputParameters = [levels]
                }
                if let narration {
                    let voice = AVURLAsset(url: narration)
                    guard let track = try await voice.loadTracks(withMediaType: .audio).first,
                          let layer = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
                    else { throw CocoaError(.fileReadCorruptFile) }
                    let range = try await track.load(.timeRange)
                    guard visible, operation == token else { return }
                    guard owner.matchesCurrent(), range.duration.seconds.isFinite, cursor.seconds.isFinite else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    let excess = range.duration.seconds - cursor.seconds
                    if excess > 0.01 {
                        if preview {
                            notice = String(format: tr("Fin de voix coupée dans l’aperçu · %.2f s. Allonge le montage pour la conserver.", "Narration trimmed in preview by %.2f s. Extend the timeline to keep it."), excess)
                        } else if approvedOverrun != excess {
                            busy = false
                            voiceOverrun = excess
                            confirmVoiceCut = true
                            return
                        }
                    }
                    let length = CMTimeMinimum(cursor, range.duration)
                    guard CMTimeCompare(length, .zero) > 0 else { throw CocoaError(.fileReadCorruptFile) }
                    try layer.insertTimeRange(CMTimeRange(start: range.start, duration: length), of: track, at: .zero)
                    let voiceMix = AVMutableAudioMixInputParameters(track: layer)
                    voiceMix.setVolume(voiceLevel, at: .zero)
                    mix.inputParameters = mix.inputParameters + [voiceMix]
                }
                guard owner.matchesCurrent() else { throw CocoaError(.fileReadUnknown) }
                guard narrationMatchesDisk() else { busy = false; notice = narrationConflict; return }
                playbackStarts = starts
                playbackCaptions = timedCaptions
                if preview {
                    let item = AVPlayerItem(asset: composition)
                    if !mix.inputParameters.isEmpty { item.audioMix = mix }
                    player = AVPlayer(playerItem: item)
                    busy = false
                    return
                }
                guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality),
                      exporter.supportedFileTypes.contains(.mp4) else { throw CocoaError(.fileWriteUnknown) }
                if !mix.inputParameters.isEmpty { exporter.audioMix = mix }
                exporter.outputURL = destination; exporter.outputFileType = .mp4
                let expectedDuration = cursor.seconds
                let expectsAudio = narration != nil || !mix.inputParameters.isEmpty
                let subtitlePayload = timedCaptions.isEmpty ? nil : NativeStudioCaption.srt(timedCaptions)
                session = exporter
                exporter.exportAsynchronously {
                    DispatchQueue.main.async {
                        guard visible, operation == token else { try? FileManager.default.removeItem(at: destination); return }
                        session = nil
                        guard owner.matchesCurrent() else { busy = false; try? FileManager.default.removeItem(at: destination); return }
                        if exporter.status == .completed {
                            Task { @MainActor in
                                defer { if operation == token { busy = false } }
                                do {
                                    let asset = AVURLAsset(url: destination)
                                    let duration = try await asset.load(.duration)
                                    let videoTracks = try await asset.loadTracks(withMediaType: .video)
                                    let audioTracks = try await asset.loadTracks(withMediaType: .audio)
                                    guard let bytes = try destination.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                                          bytes > 0, duration.seconds.isFinite, duration.seconds > 0,
                                          !videoTracks.isEmpty, !expectsAudio || !audioTracks.isEmpty else {
                                        throw CocoaError(.fileReadCorruptFile)
                                    }
                                    guard visible, operation == token, owner.matchesCurrent() else {
                                        try? FileManager.default.removeItem(at: destination)
                                        return
                                    }
                                    guard narrationMatchesDisk() else {
                                        try? FileManager.default.removeItem(at: destination)
                                        notice = narrationConflict
                                        return
                                    }
                                    outputDetails = String(format: "MP4 · %.2f s · ", duration.seconds)
                                        + ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
                                    if abs(duration.seconds - expectedDuration) > 0.25 {
                                        notice = tr("La durée du fichier diffère du montage. Vérifie la fin de la vidéo et le SRT.", "File duration differs from the timeline. Check the end of the video and the SRT.")
                                    }
                                    output = destination
                                    player = AVPlayer(url: destination)
                                } catch {
                                    try? FileManager.default.removeItem(at: destination)
                                    if operation == token { notice = tr("Export illisible ou piste manquante. Tes clips restent disponibles.", "Unreadable export or missing track. Your clips are still available.") }
                                    return
                                }
                            if let subtitlePayload {
                                let subtitles = destination.deletingPathExtension().appendingPathExtension("srt")
                                do {
                                    try Data(subtitlePayload.utf8).write(to: subtitles, options: [.atomic, .completeFileProtection])
                                    captionFile = subtitles
                                } catch {
                                    notice = tr("MP4 prêt, écriture du SRT impossible.", "MP4 ready, SRT could not be saved.")
                                }
                            }
                            }
                        } else {
                            busy = false
                            try? FileManager.default.removeItem(at: destination)
                            notice = exporter.error?.localizedDescription ?? tr("Export annulé ou impossible.", "Export cancelled or failed.")
                        }
                    }
                }
            } catch {
                try? FileManager.default.removeItem(at: destination)
                if operation == token { busy = false; session = nil; notice = error.localizedDescription }
            }
        }
    }
}
#endif
