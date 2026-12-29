import Foundation

enum NativeBriefingSpeech {
    static func text(for article: NativeBriefingContent) -> String {
        ([article.title, article.summary] + article.sections.flatMap { [$0.heading, $0.body] })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
    }

    static func narration(for article: NativeBriefingContent, paragraphSeparator: String = " ") -> String {
        ([article.title, article.summary] + article.sections.flatMap { [$0.heading, $0.body] })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { value in
                let last = value.last
                return last == "." || last == "!" || last == "?" || last == "。" || last == "؟" ? value : value + "."
            }
            .joined(separator: paragraphSeparator)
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

    static func playbackLabel(_ language: String, index: Int) -> String {
        let copy = playbackControls[language] ?? playbackControls["en"]!
        return copy[index]
    }

    private static let playbackControls: [String: [String]] = [
        "en": ["Pause", "Resume", "Reading speed"],
        "fr": ["Pause", "Reprendre", "Vitesse de lecture"],
        "de": ["Pause", "Fortsetzen", "Lesegeschwindigkeit"],
        "es": ["Pausar", "Reanudar", "Velocidad de lectura"],
        "it": ["Pausa", "Riprendi", "Velocità di lettura"],
        "pt": ["Pausar", "Retomar", "Velocidade de leitura"],
        "nl": ["Pauzeren", "Hervatten", "Leessnelheid"],
        "ar": ["إيقاف مؤقت", "استئناف", "سرعة القراءة"],
        "hi": ["रोकें", "फिर शुरू करें", "पढ़ने की गति"],
        "id": ["Jeda", "Lanjutkan", "Kecepatan membaca"],
        "ja": ["一時停止", "再開", "読み上げ速度"],
        "ko": ["일시 정지", "계속", "읽기 속도"],
        "ru": ["Пауза", "Продолжить", "Скорость чтения"],
        "tr": ["Duraklat", "Sürdür", "Okuma hızı"],
        "vi": ["Tạm dừng", "Tiếp tục", "Tốc độ đọc"],
        "zh-Hans": ["暂停", "继续", "朗读速度"]
    ]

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
import NaturalLanguage

@MainActor
final class NativeBriefingSpeechPlayer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var isPlaying = false
    @Published private(set) var isPaused = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var activeBlock: Int?
    @Published private(set) var activeRange: NSRange?
    @Published private(set) var rateMultiplier: Double = 0.93
    private var blocks: [(id: Int, range: NSRange)] = []
    private var sentences: [NSRange] = []
    @Published private(set) var spokenWord = ""
    @Published private(set) var preferredVoiceIdentifier = ""
    private let synthesizer = AVSpeechSynthesizer()
    private var current: ObjectIdentifier?
    private var lastProgressUpdate: TimeInterval = 0

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func voices(for language: String) -> [AVSpeechSynthesisVoice] {
        // Choose the best installed voice of the correct language/script, not the first system voice.
        let matching = AVSpeechSynthesisVoice.speechVoices().filter {
            NativeBriefingSpeech.voiceIndex(language: language, candidates: [$0.language]) != nil
        }
        let requested = language.lowercased().replacingOccurrences(of: "_", with: "-")
        return matching.sorted { lhs, rhs in
            if lhs.quality.rawValue != rhs.quality.rawValue {
                return lhs.quality.rawValue > rhs.quality.rawValue
            }
            let left = lhs.language.lowercased() == requested
            let right = rhs.language.lowercased() == requested
            if left != right { return left }
            return lhs.identifier < rhs.identifier
        }
    }

    func voiceSelection(for language: String) -> String {
        UserDefaults.standard.string(forKey: "vekaid.briefing.voice." + language) ?? ""
    }

    func chooseVoice(_ identifier: String, language: String) {
        stop()
        let valid = voices(for: language).contains { $0.identifier == identifier }
        preferredVoiceIdentifier = valid ? identifier : ""
        UserDefaults.standard.set(preferredVoiceIdentifier, forKey: "vekaid.briefing.voice." + language)
    }

    func availableVoice(for language: String) -> AVSpeechSynthesisVoice? {
        let installed = voices(for: language)
        return installed.first { $0.identifier == voiceSelection(for: language) } ?? installed.first
    }

    func setRate(_ value: Double) {
        guard !isPlaying else { return }
        rateMultiplier = min(1.15, max(0.75, value))
    }

    func togglePause() {
        guard isPlaying else { return }
        if isPaused {
            if synthesizer.continueSpeaking() { isPaused = false }
        } else if synthesizer.pauseSpeaking(at: .word) {
            isPaused = true
        }
    }

    func play(_ content: NativeBriefingContent) {
        guard !isPlaying, let voice = availableVoice(for: content.language) else { return }
        let values = [content.title, content.summary] + content.sections.flatMap { [$0.heading, $0.body] }
        var pieces: [String] = []
        var cursor = 0
        blocks = []
        for (index, value) in values.enumerated() {
            let plain = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !plain.isEmpty else { continue }
            let complete = [".", "!", "?", "。", "؟"].contains(String(plain.last ?? ".")) ? plain : plain + "."
            if !pieces.isEmpty { cursor += 2 }
            blocks.append((id: index, range: NSRange(location: cursor, length: (complete as NSString).length)))
            pieces.append(complete)
            cursor += (complete as NSString).length
        }
        let text = pieces.joined(separator: "\n\n")
        guard !text.isEmpty else { return }
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        sentences = tokenizer.tokens(for: text.startIndex..<text.endIndex).map { NSRange($0, in: text) }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * Float(rateMultiplier)
        utterance.pitchMultiplier = 1.0
        utterance.volume = 0.9
        utterance.preUtteranceDelay = 0.12
        utterance.postUtteranceDelay = 0.15
        lastProgressUpdate = 0
        current = ObjectIdentifier(utterance)
        progress = 0
        spokenWord = ""
        isPaused = false
        activeBlock = nil
        activeRange = nil
        isPlaying = true
        synthesizer.speak(utterance)
    }

    func stop() {
        current = nil
        _ = synthesizer.stopSpeaking(at: .immediate)
        progress = 0
        spokenWord = ""
        activeBlock = nil
        activeRange = nil
        isPaused = false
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
            // Map the actual UTF-16 delegate location to the spoken sentence and article block.
            if let block = self.blocks.first(where: { NSLocationInRange(characterRange.location, $0.range) }) {
                let sentence = self.sentences.first(where: { NSLocationInRange(characterRange.location, $0) }) ?? characterRange
                let visible = NSIntersectionRange(sentence, block.range)
                if visible.length > 0 {
                    let local = NSRange(location: visible.location - block.range.location, length: visible.length)
                    if self.activeBlock != block.id { self.activeBlock = block.id }
                    if self.activeRange != local { self.activeRange = local }
                }
            }
            let now = ProcessInfo.processInfo.systemUptime
            guard now - self.lastProgressUpdate >= 0.25 || position >= 1 else { return }
            self.lastProgressUpdate = now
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
            self.activeBlock = nil
            self.activeRange = nil
            self.isPaused = false
            self.isPlaying = false
        }
    }
}
#endif
