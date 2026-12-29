#if os(iOS) && canImport(FluidAudio)
import SwiftUI
import AVFoundation
import FluidAudio

/// Explicit opt-in experiment; text is synthesized locally after model download.
/// Existing Apple narration remains available independently.
struct NativeNeuralVoiceLab: View {
    let text: String
    let french: Bool
    @Environment(\.scenePhase) private var scenePhase
    @State private var input = ""
    @State private var confirm = false
    @State private var busy = false
    @State private var status = ""
    @State private var output: URL?
    @State private var player: AVAudioPlayer?
    @State private var work: Task<Void, Never>?
    @State private var generation = UUID()

    private func t(_ fr: String, _ en: String) -> String { french ? fr : en }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(t("Voix neuronale locale", "Local neural voice")).font(.title2.bold())
                Text(t("Expérience Pocket TTS · voix synthétique. Le premier téléchargement peut dépasser plusieurs centaines de Mo. Utilise le Wi-Fi. Le texte reste sur cet appareil.", "Pocket TTS experiment · synthetic voice. The first download can exceed several hundred MB. Use Wi-Fi. Text stays on this device."))
                    .font(.footnote)
                TextEditor(text: $input).frame(minHeight: 140)
                Text("\(input.count)/1500").font(.caption)
                Button(t("Préparer et générer", "Prepare and generate")) { confirm = true }
                    .disabled(busy || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || input.count > 1500)
                if busy {
                    ProgressView()
                    Button(t("Annuler", "Cancel")) { cancel() }
                }
                if !status.isEmpty { Text(status).font(.footnote) }
            }
            if let output {
                Section(t("Écouter et exporter", "Listen and export")) {
                    Button(t("Lire", "Play")) { player?.play() }
                    Button(t("Pause", "Pause")) { player?.pause() }
                    Button(t("Recommencer", "Restart")) { player?.currentTime = 0; player?.play() }
                    ShareLink(item: output)
                }
            }
            Section {
                Text("Pocket TTS — Kyutai (CC BY 4.0); FluidAudio (Apache 2.0).")
                    .font(.caption)
                Link("Pocket TTS", destination: URL(string: "https://github.com/kyutai-labs/pocket-tts")!)
                Link("FluidAudio", destination: URL(string: "https://github.com/FluidInference/FluidAudio/tree/v0.17.7")!)
            }
        }
        .navigationTitle(t("Voix neuronale", "Neural voice"))
        .onAppear { if input.isEmpty { input = text } }
        .confirmationDialog(t("Autoriser le téléchargement du modèle ?", "Allow model download?"), isPresented: $confirm, titleVisibility: .visible) {
            Button(t("Continuer", "Continue")) { generate() }
            Button(t("Annuler", "Cancel"), role: .cancel) {}
        } message: {
            Text(t("Un téléchargement de modèles libres peut être nécessaire. Aucun service de synthèse payant n'est utilisé.", "Open model downloads may be needed. No paid synthesis service is used."))
        }
        .onChange(of: scenePhase) { phase in if phase != .active { player?.pause(); cancel() } }
        .onDisappear { player?.stop(); cancel(); if let output { try? FileManager.default.removeItem(at: output) } }
    }

    @MainActor private func generate() {
        guard !busy, input.count <= 1500 else { return }
        player?.stop()
        if let output { try? FileManager.default.removeItem(at: output) }
        output = nil; player = nil; busy = true
        let token = UUID()
        generation = token
        let content = input
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("VEKAID-neural-" + UUID().uuidString + ".wav")
        status = t("Préparation du modèle…", "Preparing model…")
        work = Task { @MainActor in
            do {
                let manager = PocketTtsManager(language: french ? .french24L : .english, precision: .int8)
                try await manager.initialize()
                try Task.checkCancellation()
                guard generation == token else { return }
                status = t("Synthèse sur cet appareil…", "Synthesizing on device…")
                try await manager.synthesizeToFile(text: content, outputURL: file)
                try Task.checkCancellation()
                guard generation == token else { try? FileManager.default.removeItem(at: file); return }
                let audio = try AVAudioPlayer(contentsOf: file)
                audio.prepareToPlay()
                player = audio; output = file
                status = t("Fichier prêt à écouter.", "File ready to listen.")
            } catch {
                try? FileManager.default.removeItem(at: file)
                if generation == token { status = Task.isCancelled ? t("Annulé.", "Cancelled.") : error.localizedDescription }
            }
            if generation == token { busy = false; work = nil }
        }
    }

    @MainActor private func cancel() {
        guard busy else { return }
        // Do not start a second memory-intensive generation until cancellation completes.
        work?.cancel()
        status = t("Annulation demandée…", "Cancellation requested…")
    }
}
#endif
