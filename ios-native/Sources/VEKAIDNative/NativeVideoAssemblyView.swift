#if os(iOS) && canImport(AVFoundation)
import SwiftUI
import AVFoundation
import AVKit
import UniformTypeIdentifiers

/// Native local assembly, retaining source sound. Deliberately requires consistent
/// frame geometry to avoid rotated or cropped output without a compositing pipeline.
struct NativeVideoAssemblyView: View {
    let language: NativeShellLocale
    private struct Clip: Identifiable {
        let id: UUID
        let url: URL
        let title: String
        let seconds: Double
        let bytes: Int
        var startFraction: Double = 0
        var endFraction: Double = 1
        var muted = false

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
    private func tr(_ a: String, _ b: String) -> String { fr ? a : b }
    private var totalBytes: Int { clips.reduce(0) { $0 + $1.bytes } }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Montage local", "Local assembly")).font(.title2.bold())
                Text(tr("Importe jusqu’à six clips de mêmes dimensions et orientation. Découpe-les, réorganise-les et choisis le son de chaque clip avant d’exporter un MP4. Les fichiers restent sur l’appareil.", "Import up to six clips with matching dimensions and orientation. Trim, reorder and choose audio for each clip before exporting an MP4. Files stay on this device.")).font(.footnote).foregroundStyle(.secondary)
                Button { picking = true } label: { Label(tr("Ajouter un clip", "Add clip"), systemImage: "plus.circle") }
                    .disabled(busy || clips.count >= 6)
                if busy { ProgressView() }
                if !notice.isEmpty { Text(notice).font(.footnote) }
            }
            Section(tr("Ordre du montage", "Assembly order")) {
                ForEach(Array(clips.enumerated()), id: \.element.id) { index, clip in
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(index + 1). " + clip.title).font(.headline)
                        Text(String(format: "%.2f s / %.2f s", clip.selectedSeconds, clip.seconds)).font(.caption)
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
                        HStack {
                            Button { clips.swapAt(index, index - 1); discardOutput() } label: { Image(systemName: "arrow.up") }
                                .disabled(busy || index == 0).accessibilityLabel(tr("Monter", "Move up"))
                            Button { clips.swapAt(index, index + 1); discardOutput() } label: { Image(systemName: "arrow.down") }
                                .disabled(busy || index == clips.count - 1).accessibilityLabel(tr("Descendre", "Move down"))
                            Spacer()
                            Button(role: .destructive) {
                                try? FileManager.default.removeItem(at: clip.url)
                                clips.removeAll { $0.id == clip.id }; discardOutput()
                            } label: { Image(systemName: "trash") }
                                .disabled(busy).accessibilityLabel(tr("Retirer", "Remove"))
                        }.buttonStyle(.borderless)
                    }
                }
                if !clips.isEmpty {
                    Text(tr("Durée du montage", "Assembly duration") + ": " + String(format: "%.2f s", clips.reduce(0) { $0 + $1.selectedSeconds }))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button(tr("Assembler et exporter", "Assemble and export")) { assemble() }.disabled(busy || clips.count < 2)
                if busy {
                    Button(tr("Annuler l’export", "Cancel export")) { session?.cancelExport() }.disabled(session == nil)
                }
            }
            if let player, let output {
                Section(tr("Résultat", "Output")) {
                    VideoPlayer(player: player).frame(height: 240)
                    ShareLink(item: output) { Label(tr("Partager le MP4", "Share MP4"), systemImage: "square.and.arrow.up") }
                }
            }
        }
        .navigationTitle(tr("Assembler", "Assemble"))
        .fileImporter(isPresented: $picking, allowedContentTypes: [.movie]) { result in
            if case .success(let url) = result { add(url) }
        }
        .onAppear { visible = true }
        .onDisappear {
            visible = false; operation = UUID(); session?.cancelExport(); session = nil; busy = false
            discardOutput()
            for clip in clips { try? FileManager.default.removeItem(at: clip.url) }
            clips.removeAll()
        }
    }

    @MainActor private func add(_ original: URL) {
        guard !busy, clips.count < 6 else { return }
        busy = true; notice = ""
        let token = UUID(); operation = token
        Task { @MainActor in
            let suffix = original.pathExtension.lowercased()
            let local = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-assembly-" + UUID().uuidString).appendingPathExtension(["mov", "mp4", "m4v"].contains(suffix) ? suffix : "mov")
            do {
                let access = original.startAccessingSecurityScopedResource()
                defer { if access { original.stopAccessingSecurityScopedResource() } }
                let size = try original.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size > 0, size <= 200 * 1024 * 1024, totalBytes + size <= 500 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                try FileManager.default.copyItem(at: original, to: local)
                let asset = AVURLAsset(url: local)
                let duration = try await asset.load(.duration)
                let tracks = try await asset.loadTracks(withMediaType: .video)
                guard let track = tracks.first else { throw CocoaError(.fileReadCorruptFile) }
                let range = try await track.load(.timeRange)
                guard duration.seconds.isFinite, range.duration.seconds.isFinite, range.duration.seconds > 0,
                      clips.reduce(range.duration.seconds, { $0 + $1.seconds }) <= 600 else { throw CocoaError(.fileReadCorruptFile) }
                guard visible, operation == token else { try? FileManager.default.removeItem(at: local); return }
                clips.append(.init(id: UUID(), url: local, title: original.lastPathComponent, seconds: range.duration.seconds, bytes: size))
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
        if let output { try? FileManager.default.removeItem(at: output) }
        output = nil
    }

    @MainActor private func assemble() {
        guard !busy, clips.count >= 2 else { return }
        busy = true; discardOutput(); notice = ""
        let token = UUID(); operation = token
        let selection = clips
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-assembly-" + UUID().uuidString + ".mp4")
        Task { @MainActor in
            do {
                let composition = AVMutableComposition()
                guard let video = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
                      let audio = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw CocoaError(.fileWriteUnknown) }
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
                        }
                    }
                    cursor = CMTimeAdd(cursor, range.duration)
                }
                guard visible, operation == token else { return }
                if CMTimeCompare(audio.timeRange.duration, .zero) <= 0 { composition.removeTrack(audio) }
                guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality),
                      exporter.supportedFileTypes.contains(.mp4) else { throw CocoaError(.fileWriteUnknown) }
                exporter.outputURL = destination; exporter.outputFileType = .mp4
                session = exporter
                exporter.exportAsynchronously {
                    DispatchQueue.main.async {
                        guard visible, operation == token else { try? FileManager.default.removeItem(at: destination); return }
                        busy = false; session = nil
                        if exporter.status == .completed {
                            output = destination; player = AVPlayer(url: destination)
                        } else {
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
