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

    struct SpokenBlock: Equatable {
        let id: Int
        let text: String
        let visibleLength: Int
        let offset: Int
        let heading: Bool
    }

    /// The IDs are the canonical reading-view positions, even when empty blocks are skipped.
    static func blocks(for content: NativeBriefingContent) -> [SpokenBlock] {
        let values = [content.title, content.summary] + content.sections.flatMap { [$0.heading, $0.body] }
        var result: [SpokenBlock] = []
        var offset = 0
        for (id, value) in values.enumerated() {
            let plain = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !plain.isEmpty else { continue }
            let terminal = [".", "!", "?", "。", "؟", "！", "？", "…", "।", "॥"]
            let spoken = terminal.contains(String(plain.last ?? ".")) ? plain : plain + "."
            if !result.isEmpty { offset += 2 }
            result.append(.init(id: id, text: spoken, visibleLength: (plain as NSString).length,
                                offset: offset, heading: id.isMultiple(of: 2)))
            offset += (spoken as NSString).length
        }
        return result
    }

    static func sectionLabel(_ language: String) -> String {
        let labels = [
            "fr": "Écouter à partir d’une section", "en": "Listen from a section",
            "es": "Escuchar desde una sección", "de": "Ab einem Abschnitt anhören",
            "pt": "Ouvir a partir de uma seção", "it": "Ascolta da una sezione",
            "nl": "Luisteren vanaf een onderdeel", "ru": "Слушать с раздела",
            "ar": "استمع بدءًا من قسم", "zh-Hans": "从指定章节开始收听",
            "hi": "किसी अनुभाग से सुनें", "ja": "セクションから再生",
            "ko": "선택한 섹션부터 듣기", "tr": "Bir bölümden itibaren dinle",
            "id": "Dengarkan mulai dari bagian", "vi": "Nghe từ một mục"
        ]
        return labels[language] ?? "Listen from a section"
    }

    static func voiceLabel(_ language: String, index: Int) -> String {
        (voiceCopy[language] ?? voiceCopy[String(language.split(separator: "-").first ?? "")] ?? voiceCopy["en"]!)[index]
    }

    private static let voiceCopy: [String: [String]] = [
        "fr": ["Automatique", "Choisir la voix", "Écouter un extrait", "Voix premium", "Voix améliorée", "Voix standard", "Pour une narration plus naturelle, télécharge une voix améliorée dans les réglages d’accessibilité de ton iPhone.", "Aucune voix disponible pour cette langue.", "Bienvenue dans VEKAID. Prenons le temps de comprendre les nouveautés et leurs conséquences concrètes."],
        "en": ["Automatic", "Choose voice", "Listen to a sample", "Premium voice", "Enhanced voice", "Standard voice", "For more natural narration, download an enhanced voice in your iPhone accessibility settings.", "No voice is available for this language.", "Welcome to VEKAID. Let’s take a moment to understand what is new and what it means in practice."],
        "de": ["Automatisch", "Stimme wählen", "Hörprobe", "Premium-Stimme", "Verbesserte Stimme", "Standardstimme", "Lade für eine natürlichere Wiedergabe eine verbesserte Stimme in den Bedienungshilfen deines iPhones herunter.", "Keine Stimme für diese Sprache verfügbar.", "Willkommen bei VEKAID. Nehmen wir uns Zeit, die Neuigkeiten und ihre praktischen Folgen zu verstehen."],
        "es": ["Automática", "Elegir voz", "Escuchar muestra", "Voz prémium", "Voz mejorada", "Voz estándar", "Descarga una voz mejorada en los ajustes de accesibilidad del iPhone para una narración más natural.", "No hay voz disponible para este idioma.", "Te damos la bienvenida a VEKAID. Veamos qué ha cambiado y qué significa en la práctica."],
        "it": ["Automatica", "Scegli voce", "Ascolta un esempio", "Voce premium", "Voce migliorata", "Voce standard", "Scarica una voce migliorata nelle impostazioni di accessibilità di iPhone per una narrazione più naturale.", "Nessuna voce disponibile per questa lingua.", "Benvenuto in VEKAID. Dedichiamo del tempo a capire le novità e le loro conseguenze pratiche."],
        "pt": ["Automática", "Escolher voz", "Ouvir amostra", "Voz premium", "Voz melhorada", "Voz normal", "Para uma narração mais natural, descarrega uma voz melhorada nas definições de acessibilidade do iPhone.", "Não há voz disponível para este idioma.", "Bem-vindo ao VEKAID. Vamos perceber as novidades e o que significam na prática."],
        "nl": ["Automatisch", "Stem kiezen", "Fragment beluisteren", "Premiumstem", "Verbeterde stem", "Standaardstem", "Download een verbeterde stem via de toegankelijkheidsinstellingen van je iPhone voor natuurlijkere spraak.", "Geen stem beschikbaar voor deze taal.", "Welkom bij VEKAID. Laten we de tijd nemen om het nieuws en de praktische gevolgen te begrijpen."],
        "ar": ["تلقائي", "اختيار الصوت", "استماع إلى عينة", "صوت متميز", "صوت محسّن", "صوت قياسي", "للحصول على سرد أكثر طبيعية، نزّل صوتًا محسّنًا من إعدادات تسهيلات الاستخدام في آيفون.", "لا يوجد صوت متاح لهذه اللغة.", "مرحبًا بك في VEKAID. لنأخذ وقتنا لفهم المستجدات وما تعنيه عمليًا."],
        "hi": ["स्वचालित", "आवाज़ चुनें", "नमूना सुनें", "प्रीमियम आवाज़", "बेहतर आवाज़", "मानक आवाज़", "अधिक स्वाभाविक वाचन के लिए iPhone की ऐक्सेसिबिलिटी सेटिंग में बेहतर आवाज़ डाउनलोड करें।", "इस भाषा की आवाज़ उपलब्ध नहीं है।", "VEKAID में आपका स्वागत है। आइए समझें कि नया क्या है और व्यवहार में इसका क्या अर्थ है।"],
        "id": ["Otomatis", "Pilih suara", "Dengarkan contoh", "Suara premium", "Suara ditingkatkan", "Suara standar", "Untuk narasi alami, unduh suara berkualitas tinggi di pengaturan aksesibilitas iPhone.", "Tidak ada suara untuk bahasa ini.", "Selamat datang di VEKAID. Mari kita pahami hal baru dan maknanya dalam praktik."],
        "ja": ["自動", "音声を選択", "サンプルを聞く", "プレミアム音声", "拡張音声", "標準音声", "より自然な読み上げには、iPhoneのアクセシビリティ設定で拡張音声をダウンロードしてください。", "この言語の音声は利用できません。", "VEKAIDへようこそ。新しい情報と、それが実際に何を意味するのかを一緒に理解しましょう。"],
        "ko": ["자동", "음성 선택", "샘플 듣기", "프리미엄 음성", "향상된 음성", "표준 음성", "더 자연스러운 낭독을 위해 iPhone 손쉬운 사용 설정에서 향상된 음성을 다운로드하세요.", "이 언어의 음성을 사용할 수 없습니다.", "VEKAID에 오신 것을 환영합니다. 새로운 소식과 실제로 어떤 의미가 있는지 함께 알아보겠습니다."],
        "ru": ["Автоматически", "Выбрать голос", "Прослушать образец", "Премиум-голос", "Улучшенный голос", "Стандартный голос", "Для более естественного звучания загрузите улучшенный голос в настройках универсального доступа iPhone.", "Для этого языка нет доступного голоса.", "Добро пожаловать в VEKAID. Давайте разберёмся в новостях и их практическом значении."],
        "tr": ["Otomatik", "Ses seç", "Örnek dinle", "Premium ses", "Geliştirilmiş ses", "Standart ses", "Daha doğal anlatım için iPhone erişilebilirlik ayarlarından geliştirilmiş ses indir.", "Bu dil için ses mevcut değil.", "VEKAID'e hoş geldin. Yenilikleri ve pratikte ne anlama geldiklerini birlikte anlayalım."],
        "vi": ["Tự động", "Chọn giọng", "Nghe mẫu", "Giọng cao cấp", "Giọng nâng cao", "Giọng tiêu chuẩn", "Để đọc tự nhiên hơn, hãy tải giọng nâng cao trong cài đặt trợ năng iPhone.", "Không có giọng đọc cho ngôn ngữ này.", "Chào mừng đến với VEKAID. Hãy dành chút thời gian để hiểu tin mới và ý nghĩa thực tế của chúng."],
        "zh-Hans": ["自动", "选择语音", "试听", "优质语音", "增强语音", "标准语音", "若要获得更自然的朗读，请在 iPhone 辅助功能设置中下载增强语音。", "此语言没有可用语音。", "欢迎使用 VEKAID。让我们一起了解最新动态以及它们在实际工作中的意义。"]
    ]

    static func playbackLabel(_ language: String, index: Int) -> String {
        let copy = playbackControls[language] ?? playbackControls["en"]!
        return copy[index]
    }

    static func backgroundLabel(_ language: String) -> String {
        (backgroundCopy[language] ?? backgroundCopy["en"]!).0
    }

    static func backgroundUnavailableLabel(_ language: String) -> String {
        (backgroundCopy[language] ?? backgroundCopy["en"]!).1
    }

    private static let backgroundCopy: [String: (String, String)] = [
        "fr": ("Continuer la lecture écran verrouillé", "Audio en arrière-plan indisponible. Garde cet écran ouvert."),
        "en": ("Keep playing when locked", "Background audio unavailable. Keep this screen open."),
        "de": ("Bei gesperrtem Bildschirm weiterlesen", "Hintergrundaudio nicht verfügbar. Lass diesen Bildschirm geöffnet."),
        "es": ("Seguir leyendo con la pantalla bloqueada", "Audio en segundo plano no disponible. Mantén esta pantalla abierta."),
        "it": ("Continua ad ascoltare con lo schermo bloccato", "Audio in background non disponibile. Mantieni aperta questa schermata."),
        "pt": ("Continuar a leitura com o ecrã bloqueado", "Áudio em segundo plano indisponível. Mantém este ecrã aberto."),
        "nl": ("Blijf lezen met vergrendeld scherm", "Achtergrondaudio niet beschikbaar. Houd dit scherm open."),
        "ar": ("متابعة القراءة مع قفل الشاشة", "الصوت في الخلفية غير متاح. أبقِ هذه الشاشة مفتوحة."),
        "hi": ("लॉक स्क्रीन के साथ पढ़ना जारी रखें", "पृष्ठभूमि ऑडियो उपलब्ध नहीं है। इस स्क्रीन को खुला रखें।"),
        "id": ("Lanjutkan membaca saat layar terkunci", "Audio latar belakang tidak tersedia. Biarkan layar ini tetap terbuka."),
        "ja": ("画面ロック中も読み上げを続ける", "バックグラウンド再生を利用できません。この画面を開いたままにしてください。"),
        "ko": ("화면 잠금 상태에서 계속 듣기", "백그라운드 오디오를 사용할 수 없습니다. 이 화면을 열린 상태로 유지하세요."),
        "ru": ("Продолжать чтение при заблокированном экране", "Фоновое аудио недоступно. Не закрывайте этот экран."),
        "tr": ("Ekran kilitliyken okumaya devam et", "Arka plan sesi kullanılamıyor. Bu ekranı açık tut."),
        "vi": ("Tiếp tục đọc khi khóa màn hình", "Không khả dụng âm thanh nền. Giữ màn hình này mở."),
        "zh-Hans": ("锁屏时继续朗读", "后台音频不可用。请保持此屏幕打开。")
    ]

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
import MediaPlayer
import Combine
import NaturalLanguage

@MainActor
final class NativeBriefingSpeechPlayer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var isPlaying = false
    @Published private(set) var isPaused = false
    @Published private(set) var isPreviewing = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var activeBlock: Int?
    @Published private(set) var activeRange: NSRange?
    @Published private(set) var rateMultiplier: Double = 0.93
    private struct Segment {
        let block: NativeBriefingSpeech.SpokenBlock
        let sentences: [NSRange]
    }
    private var segments: [ObjectIdentifier: Segment] = [:]
    private var retainedUtterances: [AVSpeechUtterance] = []
    private var totalLength = 1
    private var previewID: ObjectIdentifier?
    private var rateLanguage = ""
    @Published private(set) var spokenWord = ""
    @Published private(set) var preferredVoiceIdentifier = ""
    private let synthesizer = AVSpeechSynthesizer()
    private var lastProgressUpdate: TimeInterval = 0

    @Published private(set) var backgroundActive = false
    @Published private(set) var audioUnavailable = false
    private var commands: [(MPRemoteCommand, Any)] = []
    private var sessionID = UUID()
    private var priorAudio: (AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)?
    private var sessionEvents = Set<AnyCancellable>()

    override init() {
        super.init()
        synthesizer.delegate = self
        let center = NotificationCenter.default
        center.publisher(for: AVAudioSession.interruptionNotification)
            .compactMap { $0.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt }
            .filter { $0 == AVAudioSession.InterruptionType.began.rawValue }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.suspendPlayback() }
            .store(in: &sessionEvents)
        center.publisher(for: AVAudioSession.routeChangeNotification)
            .compactMap { $0.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt }
            .filter { $0 == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.suspendPlayback() }
            .store(in: &sessionEvents)
        center.publisher(for: AVAudioSession.mediaServicesWereResetNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.stop() }
            .store(in: &sessionEvents)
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
        let stored = UserDefaults.standard.string(forKey: "vekaid.briefing.voice." + language) ?? ""
        return voices(for: language).contains(where: { $0.identifier == stored }) ? stored : ""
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

    func configure(language: String) {
        guard !isPlaying, !isPreviewing else { return }
        rateLanguage = language
        let raw = UserDefaults.standard.object(forKey: "vekaid.briefing.rate." + language) as? Double ?? 0.93
        rateMultiplier = raw.isFinite ? min(1.15, max(0.75, raw)) : 0.93
    }

    func setRate(_ value: Double) {
        guard !isPlaying, !isPreviewing, value.isFinite else { return }
        rateMultiplier = min(1.15, max(0.75, value))
        if !rateLanguage.isEmpty {
            UserDefaults.standard.set(rateMultiplier, forKey: "vekaid.briefing.rate." + rateLanguage)
        }
    }

    func preview(language: String) {
        guard !isPlaying, !isPreviewing, let voice = availableVoice(for: language) else { return }
        let utterance = AVSpeechUtterance(string: NativeBriefingSpeech.voiceLabel(language, index: 8))
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * Float(rateMultiplier)
        utterance.volume = 0.9
        previewID = ObjectIdentifier(utterance)
        retainedUtterances = [utterance]
        isPreviewing = true
        synthesizer.speak(utterance)
    }

    private func startBackground(title: String) {
        let audio = AVAudioSession.sharedInstance()
        let previous = (audio.category, audio.mode, audio.categoryOptions)
        do {
            try audio.setCategory(.playback, mode: .spokenAudio)
            try audio.setActive(true)
        } catch {
            try? audio.setCategory(previous.0, mode: previous.1, options: previous.2)
            audioUnavailable = true
            return
        }
        priorAudio = previous
        backgroundActive = true
        let center = MPRemoteCommandCenter.shared()
        let owner = sessionID
        for (index, command) in [center.playCommand, center.pauseCommand, center.togglePlayPauseCommand, center.stopCommand].enumerated() {
            let token = command.addTarget { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.sessionID == owner, self.backgroundActive, self.isPlaying else { return }
                    switch index {
                    case 0: if self.isPaused { self.togglePause() }
                    case 1: if !self.isPaused { self.suspendPlayback() }
                    case 2: self.togglePause()
                    default: self.stop()
                    }
                }
                return .success
            }
            commands.append((command, token))
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: title, MPMediaItemPropertyArtist: "VEKAID",
            MPNowPlayingInfoPropertyPlaybackRate: 1.0
        ]
    }

    private func updatePlaybackRate() {
        guard backgroundActive else { return }
        let center = MPNowPlayingInfoCenter.default()
        var info = center.nowPlayingInfo ?? [:]
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPaused ? 0.0 : 1.0
        center.nowPlayingInfo = info
    }

    private func endBackground() {
        guard backgroundActive else { return }
        sessionID = UUID()
        for (command, token) in commands { command.removeTarget(token) }
        commands.removeAll()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        backgroundActive = false
        let audio = AVAudioSession.sharedInstance()
        if let previous = priorAudio, audio.category == .playback, audio.mode == .spokenAudio {
            try? audio.setActive(false, options: .notifyOthersOnDeactivation)
            try? audio.setCategory(previous.0, mode: previous.1, options: previous.2)
        }
        priorAudio = nil
    }

    func suspendPlayback() {
        if isPreviewing { stop(); return }
        guard isPlaying, !isPaused else { return }
        if synthesizer.isPaused || synthesizer.pauseSpeaking(at: .immediate) {
            isPaused = true
            updatePlaybackRate()
        } else {
            stop()
        }
    }

    func togglePause() {
        guard isPlaying else { return }
        if isPaused {
            if synthesizer.continueSpeaking() { isPaused = false; updatePlaybackRate() } else { stop() }
        } else if synthesizer.pauseSpeaking(at: .word) {
            isPaused = true
            updatePlaybackRate()
        }
    }

    func play(_ content: NativeBriefingContent, background: Bool = false, startingAt blockID: Int = 0) {
        guard !isPlaying, let voice = availableVoice(for: content.language) else { return }
        if isPreviewing { stop() }
        let blocks = NativeBriefingSpeech.blocks(for: content).filter { $0.id >= blockID }
        guard let first = blocks.first, let last = blocks.last else { return }
        totalLength = max(1, last.offset + (last.text as NSString).length)
        segments = [:]
        retainedUtterances = []
        for block in blocks {
            let tokenizer = NLTokenizer(unit: .sentence)
            tokenizer.string = block.text
            tokenizer.setLanguage(NLLanguage(rawValue: content.language))
            let sentenceRanges = tokenizer.tokens(for: block.text.startIndex..<block.text.endIndex).map { NSRange($0, in: block.text) }
            let utterance = AVSpeechUtterance(string: block.text)
            utterance.voice = voice
            // Human-like phrase boundaries rather than one long monotonous utterance.
            // Keep pitch nearly neutral; an actual premium voice supplies the prosody.
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * Float(rateMultiplier * (block.heading ? 0.96 : 1.0))
            utterance.pitchMultiplier = 1.0
            utterance.volume = 0.9
            utterance.preUtteranceDelay = block.id == first.id ? 0.10 : 0
            utterance.postUtteranceDelay = block.heading ? 0.22 : 0.32
            segments[ObjectIdentifier(utterance)] = Segment(block: block, sentences: sentenceRanges)
            retainedUtterances.append(utterance)
        }
        lastProgressUpdate = 0
        progress = Double(first.offset) / Double(totalLength)
        spokenWord = ""
        isPaused = false
        activeBlock = nil
        activeRange = nil
        audioUnavailable = false
        if background { startBackground(title: content.title) }
        isPlaying = true
        for utterance in retainedUtterances { synthesizer.speak(utterance) }
    }

    func stop() {
        segments = [:]
        previewID = nil
        _ = synthesizer.stopSpeaking(at: .immediate)
        endBackground()
        retainedUtterances = []
        progress = 0
        spokenWord = ""
        activeBlock = nil
        activeRange = nil
        isPaused = false
        isPlaying = false
        isPreviewing = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       willSpeakRangeOfSpeechString characterRange: NSRange,
                                       utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let text = utterance.speechString as NSString
        guard characterRange.location != NSNotFound, characterRange.location >= 0,
              characterRange.location < text.length,
              characterRange.length >= 0,
              characterRange.length <= text.length - characterRange.location else { return }
        let word = text.substring(with: characterRange)
        Task { @MainActor [weak self] in
            guard let self, let segment = self.segments[id], self.isPlaying else { return }
            if let active = self.activeBlock, active > segment.block.id { return }
            let sentence = segment.sentences.first(where: { NSLocationInRange(characterRange.location, $0) }) ?? characterRange
            let visible = NSIntersectionRange(sentence, NSRange(location: 0, length: segment.block.visibleLength))
            if visible.length > 0 {
                if self.activeBlock != segment.block.id { self.activeBlock = segment.block.id }
                if self.activeRange != visible { self.activeRange = visible }
            }
            let position = Double(segment.block.offset + NSMaxRange(characterRange)) / Double(self.totalLength)
            let now = ProcessInfo.processInfo.systemUptime
            guard now - self.lastProgressUpdate >= 0.25 || position >= 1 else { return }
            self.lastProgressUpdate = now
            self.progress = max(self.progress, min(1, position))
            self.spokenWord = word
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self else { return }
            if self.previewID == id { self.stop(); return }
            guard self.segments.removeValue(forKey: id) != nil else { return }
            if self.segments.isEmpty {
                // A natural finish stays complete until replay or explicit stop; only stop() resets to zero.
                self.stop()
                self.progress = 1
            }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self, self.previewID == id || self.segments[id] != nil else { return }
            self.stop()
        }
    }
}
#endif
