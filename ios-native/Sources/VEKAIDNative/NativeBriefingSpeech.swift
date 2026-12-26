import Foundation

enum NativeBriefingSpeech {
    static func text(for article: NativeBriefingContent) -> String {
        ([article.title, article.summary] + article.sections.flatMap { [$0.heading, $0.body] })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
    }

    /// Prefer the exact locale. Never substitute another spoken language or Chinese script.
    static func voiceIndex(language: String, candidates: [String]) -> Int? {
        func tag(_ value: String) -> String {
            value.lowercased().replacingOccurrences(of: "_", with: "-")
        }
        let preferred = tag(language)
        let normalized = candidates.map(tag)
        if let match = normalized.firstIndex(of: preferred) { return match }
        let base = preferred.split(separator: "-").first
        if base == "zh" {
            let wantsHans = ["zh-hans", "zh-cn", "zh-sg"].contains(preferred)
            let wantsHant = ["zh-hant", "zh-tw", "zh-hk", "zh-mo"].contains(preferred)
            return normalized.firstIndex { candidate in
                let buckets = wantsHans ? ["zh-hans", "zh-cn", "zh-sg"] :
                    wantsHant ? ["zh-hant", "zh-tw", "zh-hk", "zh-mo"] : []
                return buckets.contains { candidate == $0 || candidate.hasPrefix($0 + "-") }
            }
        }
        return normalized.firstIndex { $0.split(separator: "-").first == base }
    }

    static func title(_ language: String, stopping: Bool) -> String {
        let copy = controls[language] ?? controls["en"]!
        return stopping ? copy.1 : copy.0
    }

    static func hasCopy(_ language: String) -> Bool { controls[language] != nil }

    // Labels 10–11 of the pinned Web accessibility.js; no change to article text/provenance.
    private static let controls: [String: (String, String)] = [
        "fr": ("Lecture vocale", "Arrêter"),
        "en": ("Read aloud", "Stop"),
        "de": ("Vorlesen", "Stopp"),
        "zh-Hans": ("朗读", "停止"),
        "es": ("Leer en voz alta", "Detener"),
        "it": ("Leggi ad alta voce", "Interrompi"),
        "pt": ("Ler em voz alta", "Parar"),
        "ja": ("読み上げ", "停止"),
        "ko": ("소리 내어 읽기", "정지"),
        "ar": ("قراءة بصوت عالٍ", "إيقاف"),
        "ru": ("Читать вслух", "Остановить"),
        "hi": ("ज़ोर से पढ़ें", "रोकें"),
        "tr": ("Sesli oku", "Durdur"),
        "vi": ("Đọc thành tiếng", "Dừng"),
        "nl": ("Voorlezen", "Stop"),
        "id": ("Bacakan", "Berhenti"),
    ]
}

#if os(iOS) && canImport(AVFoundation)
import AVFoundation
import Combine

@MainActor
final class NativeBriefingSpeechPlayer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var isPlaying = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var spokenWord = ""
    private let synthesizer = AVSpeechSynthesizer()
    private var current: ObjectIdentifier?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func availableVoice(for language: String) -> AVSpeechSynthesisVoice? {
        // Select an available iOS voice; this app never requests a voice download.
        let voices = AVSpeechSynthesisVoice.speechVoices()
        guard let index = NativeBriefingSpeech.voiceIndex(language: language, candidates: voices.map(\.language))
        else { return nil }
        return voices[index]
    }

    func play(_ content: NativeBriefingContent) {
        guard !isPlaying, let voice = availableVoice(for: content.language) else { return }
        let text = NativeBriefingSpeech.text(for: content)
        guard !text.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        current = ObjectIdentifier(utterance)
        progress = 0
        spokenWord = ""
        isPlaying = true
        synthesizer.speak(utterance)
    }

    func stop() {
        current = nil
        _ = synthesizer.stopSpeaking(at: .immediate)
        progress = 0
        spokenWord = ""
        isPlaying = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       willSpeakRangeOfSpeechString characterRange: NSRange,
                                       utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let text = utterance.speechString as NSString
        guard characterRange.location != NSNotFound, characterRange.location < text.length,
              characterRange.length <= text.length - characterRange.location else { return }
        let word = text.substring(with: characterRange)
        let position = Double(NSMaxRange(characterRange)) / Double(max(1, text.length))
        Task { @MainActor [weak self] in
            guard let self, self.current == id else { return }
            self.progress = position
            self.spokenWord = word
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didFinish utterance: AVSpeechUtterance) {
        finish(ObjectIdentifier(utterance))
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didCancel utterance: AVSpeechUtterance) {
        finish(ObjectIdentifier(utterance))
    }

    private nonisolated func finish(_ id: ObjectIdentifier) {
        Task { @MainActor [weak self] in
            guard let self, self.current == id else { return }
            self.current = nil
            self.progress = 0
            self.spokenWord = ""
            self.isPlaying = false
        }
    }
}
#endif
