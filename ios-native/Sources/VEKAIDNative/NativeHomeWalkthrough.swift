import SwiftUI

/// Device-local onboarding preference, matching the existing onboarding scope.
enum NativeHomeWalkthrough: Int {
    static let preferenceKey = "vekaid.native.homeWalkthrough.v1"
    case inactive, missions, academy, finished

    func visitingWork() -> Self { self == .missions ? .academy : self }
    func visitingAcademy() -> Self {
        self == .missions || self == .academy ? .finished : self
    }

    func message(_ locale: String) -> String? {
        let row = Self.labels[locale] ?? Self.labels["en"]!
        switch self {
        case .missions: return row[0]
        case .academy: return row[1]
        case .inactive, .finished: return nil
        }
    }

    static func replayTitle(_ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[2]
    }

    static func hasCompleteCopy(_ locale: String) -> Bool {
        guard let row = labels[locale], row.count == 3 else { return false }
        return row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": ["Ouvrez Missions pour créer ou reprendre votre travail.", "Ouvrez l’Académie pour choisir un parcours et commencer à apprendre.", "Relancer la visite guidée"],
        "en": ["Open Missions to create or resume your work.", "Open Academy to choose a learning path and start learning.", "Restart guided tour"],
        "ar": ["افتح المهام لإنشاء عملك أو متابعته.", "افتح الأكاديمية لاختيار مسار والبدء بالتعلّم.", "إعادة الجولة الإرشادية"],
        "de": ["Öffne Aufgaben, um Arbeit zu erstellen oder fortzusetzen.", "Öffne die Akademie, wähle einen Lernpfad und beginne zu lernen.", "Einführung erneut starten"],
        "es": ["Abre Misiones para crear o retomar tu trabajo.", "Abre la Academia para elegir un itinerario y empezar a aprender.", "Reiniciar visita guiada"],
        "hi": ["काम बनाने या जारी रखने के लिए मिशन खोलें।", "सीखने का रास्ता चुनने और शुरू करने के लिए अकादमी खोलें।", "निर्देशित भ्रमण फिर शुरू करें"],
        "id": ["Buka Misi untuk membuat atau melanjutkan pekerjaan.", "Buka Akademi untuk memilih jalur belajar dan mulai belajar.", "Mulai ulang tur panduan"],
        "it": ["Apri Missioni per creare o riprendere il tuo lavoro.", "Apri l’Accademia per scegliere un percorso e iniziare a imparare.", "Riavvia la visita guidata"],
        "ja": ["ミッションを開いて作業を作成または再開しましょう。", "アカデミーを開き、学習コースを選んで始めましょう。", "ガイドをもう一度見る"],
        "ko": ["미션을 열어 작업을 만들거나 이어서 진행하세요.", "아카데미를 열어 학습 경로를 선택하고 학습을 시작하세요.", "안내 다시 시작"],
        "nl": ["Open Missies om werk aan te maken of te hervatten.", "Open de Academie om een leertraject te kiezen en te beginnen.", "Rondleiding opnieuw starten"],
        "pt": ["Abra Missões para criar ou retomar seu trabalho.", "Abra a Academia para escolher um percurso e começar a aprender.", "Reiniciar visita guiada"],
        "ru": ["Откройте задачи, чтобы создать или продолжить работу.", "Откройте Академию, выберите учебный путь и начните обучение.", "Повторить экскурсию"],
        "tr": ["Çalışma oluşturmak veya sürdürmek için Görevleri açın.", "Öğrenme yolu seçmek ve başlamak için Akademiyi açın.", "Rehberli turu yeniden başlat"],
        "vi": ["Mở Nhiệm vụ để tạo hoặc tiếp tục công việc.", "Mở Học viện để chọn lộ trình và bắt đầu học.", "Bắt đầu lại hướng dẫn"],
        "zh-Hans": ["打开任务，创建或继续你的工作。", "打开学院，选择学习路径并开始学习。", "重新开始引导"]
    ]
}

/// Inline and adjacent to the actual destination; no dimming, spotlight overlay,
/// auto-navigation, animation, focus trap or new dependency. iOS 16 compatible.
struct NativeHomeWalkthroughTip: View {
    let step: NativeHomeWalkthrough
    let language: NativeShellLocale
    let dismiss: () -> Void

    var body: some View {
        if let message = step.message(language.identifier) {
            VEKAIDPanel {
                VStack(alignment: .leading, spacing: 6) {
                    Label {
                        Text(verbatim: message)
                            .font(.subheadline)
                            .foregroundStyle(VEKAIDTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "arrow.down.circle")
                            .foregroundStyle(VEKAIDTheme.accessibleAccent)
                            .accessibilityHidden(true)
                    }
                    .accessibilityIdentifier(step == .missions ? "native-walkthrough-missions" : "native-walkthrough-academy")
                    Button(action: dismiss) {
                        Text(NativeOnboarding.text(.skip, locale: language.identifier))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(VEKAIDTheme.accessibleAccent)
                            .frame(minHeight: 44, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native-walkthrough-skip")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}


/// A permanent, optional entry point for both new and returning users. Each guide
/// action opens the actual destination; no demo data, account or progress is created.
enum NativeProductGuideDestination: String, CaseIterable {
    case academy, work, briefing, code, profile, live

    var icon: String {
        switch self {
        case .academy: return "graduationcap"
        case .work: return "briefcase"
        case .briefing: return "newspaper"
        case .code: return "chevron.left.forwardslash.chevron.right"
        case .profile: return "person.crop.circle"
        case .live: return "antenna.radiowaves.left.and.right"
        }
    }

    func title(_ language: NativeShellLocale) -> String {
        switch self {
        case .academy: return language.text(.academy)
        case .work: return language.text(.missions)
        case .briefing: return language.text(.dailyBriefing)
        case .code: return "Code Intelligence"
        case .profile: return language.text(.you)
        case .live: return NativeOnboarding.title(.computer, locale: language.identifier)
        }
    }
}

enum NativeProductGuideCopy {
    static func purpose(_ locale: String) -> String { row(locale)[0] }
    static func instruction(_ destination: NativeProductGuideDestination, _ locale: String) -> String {
        if destination == .live {
            return NativeLiveCopy.text(.offline, locale) + " · " + NativeLiveCopy.text(.readOnly, locale)
        }
        return row(locale)[NativeProductGuideDestination.allCases.firstIndex(of: destination)! + 1]
    }
    static func hasCompleteCopy(_ locale: String) -> Bool {
        labels[locale]?.count == 6 && labels[locale]!.allSatisfy { !$0.isEmpty }
    }
    private static func row(_ locale: String) -> [String] { labels[locale] ?? labels["en"]! }
    private static let labels: [String: [String]] = [
        "fr": ["Apprenez l’informatique et la cybersécurité, organisez vos projets et suivez l’actualité technique.", "Choisissez un parcours, lisez une leçon et répondez à une question pour progresser.", "Créez une mission, notez votre objectif et cochez-la lorsque le travail est terminé.", "Consultez les nouvelles mondiales, leur date et leurs sources vérifiables.", "Collez un extrait ou essayez un exemple : les règles locales expliquent le code sans l’exécuter.", "Retrouvez vos réglages, vos données locales, l’aide et les rappels facultatifs."],
        "en": ["Learn IT and cybersecurity, organize your projects and keep up with tech news.", "Choose a learning path, read a lesson and answer a question to make progress.", "Create a mission, write down your goal and mark it complete when the work is done.", "Read global news, check its date and follow verified sources.", "Paste a snippet or try an example: local rules explain code without running it.", "Find settings, local data, help and optional reminders."],
        "ar": ["تعلّم تقنية المعلومات والأمن السيبراني، ونظّم مشاريعك وتابع أخبار التقنية.", "اختر مسارًا واقرأ درسًا وأجب عن سؤال لتتقدم.", "أنشئ مهمة واكتب هدفك وحددها مكتملة عند الانتهاء.", "اقرأ الأخبار العالمية وتحقق من التاريخ والمصادر.", "ألصق مقطعًا أو جرّب مثالًا؛ القواعد المحلية تشرح الكود دون تشغيله.", "اعثر على الإعدادات والبيانات المحلية والمساعدة والتذكيرات الاختيارية."],
        "de": ["Lerne IT und Cybersicherheit, organisiere Projekte und verfolge Techniknachrichten.", "Wähle einen Lernpfad, lies eine Lektion und beantworte eine Frage.", "Erstelle eine Aufgabe mit deinem Ziel und markiere sie nach Abschluss.", "Lies weltweite Nachrichten mit Datum und überprüften Quellen.", "Füge Code ein oder teste ein Beispiel: lokale Regeln erklären ihn ohne Ausführung.", "Hier findest du Einstellungen, lokale Daten, Hilfe und optionale Erinnerungen."],
        "es": ["Aprende informática y ciberseguridad, organiza proyectos y sigue las noticias tecnológicas.", "Elige un itinerario, lee una lección y responde una pregunta.", "Crea una misión, anota tu objetivo y márcala al terminar.", "Lee noticias mundiales con su fecha y fuentes verificadas.", "Pega código o prueba un ejemplo: las reglas locales lo explican sin ejecutarlo.", "Encuentra ajustes, datos locales, ayuda y recordatorios opcionales."],
        "hi": ["आईटी और साइबर सुरक्षा सीखें, प्रोजेक्ट व्यवस्थित करें और तकनीकी समाचार पढ़ें।", "सीखने का मार्ग चुनें, पाठ पढ़ें और प्रश्न का उत्तर दें।", "मिशन बनाएँ, लक्ष्य लिखें और पूरा होने पर चिह्नित करें।", "विश्व समाचार, तारीख और सत्यापित स्रोत देखें।", "कोड चिपकाएँ या उदाहरण आज़माएँ: स्थानीय नियम बिना चलाए समझाते हैं।", "सेटिंग्स, स्थानीय डेटा, मदद और वैकल्पिक रिमाइंडर पाएँ।"],
        "id": ["Pelajari TI dan keamanan siber, atur proyek, dan ikuti berita teknologi.", "Pilih jalur belajar, baca pelajaran, dan jawab pertanyaan.", "Buat misi, tulis tujuan, lalu tandai selesai saat pekerjaan tuntas.", "Baca berita global beserta tanggal dan sumber terverifikasi.", "Tempel kode atau coba contoh: aturan lokal menjelaskan tanpa menjalankannya.", "Temukan pengaturan, data lokal, bantuan, dan pengingat opsional."],
        "it": ["Impara informatica e cybersicurezza, organizza progetti e segui le notizie tecnologiche.", "Scegli un percorso, leggi una lezione e rispondi a una domanda.", "Crea una missione, annota l’obiettivo e segnala il completamento.", "Leggi notizie internazionali con data e fonti verificate.", "Incolla codice o prova un esempio: regole locali lo spiegano senza eseguirlo.", "Trova impostazioni, dati locali, aiuto e promemoria facoltativi."],
        "ja": ["IT とサイバーセキュリティを学び、プロジェクトを整理し、技術ニュースを追いましょう。", "学習コースを選び、レッスンを読んで問題に答えます。", "タスクを作成し、目標を書き、完了したらチェックします。", "世界のニュースと日付、検証された情報源を確認します。", "コードを貼り付けるか例を試します。実行せずにローカルルールで説明します。", "設定、ローカルデータ、ヘルプ、任意の通知を確認できます。"],
        "ko": ["IT와 사이버 보안을 배우고 프로젝트를 관리하며 기술 뉴스를 확인하세요.", "학습 경로를 선택하고 강의를 읽은 뒤 질문에 답하세요.", "미션을 만들고 목표를 적은 뒤 완료하면 표시하세요.", "세계 뉴스의 날짜와 검증된 출처를 확인하세요.", "코드를 붙여넣거나 예제를 사용하세요. 실행 없이 로컬 규칙으로 설명합니다.", "설정, 로컬 데이터, 도움말, 선택적 알림을 확인하세요."],
        "nl": ["Leer IT en cybersecurity, organiseer projecten en volg technieuws.", "Kies een leertraject, lees een les en beantwoord een vraag.", "Maak een missie, noteer je doel en markeer deze wanneer je klaar bent.", "Lees wereldnieuws met datum en gecontroleerde bronnen.", "Plak code of probeer een voorbeeld: lokale regels leggen code uit zonder uitvoering.", "Vind instellingen, lokale gegevens, hulp en optionele herinneringen."],
        "pt": ["Aprenda TI e cibersegurança, organize projetos e acompanhe notícias de tecnologia.", "Escolha um percurso, leia uma lição e responda a uma pergunta.", "Crie uma missão, anote o objetivo e marque-a como concluída.", "Leia notícias globais com data e fontes verificadas.", "Cole código ou experimente um exemplo: regras locais explicam sem executar.", "Encontre definições, dados locais, ajuda e lembretes opcionais."],
        "ru": ["Изучайте ИТ и кибербезопасность, организуйте проекты и следите за новостями технологий.", "Выберите курс, прочитайте урок и ответьте на вопрос.", "Создайте задачу, запишите цель и отметьте её после завершения.", "Читайте мировые новости с датой и проверенными источниками.", "Вставьте код или попробуйте пример: локальные правила объяснят его без запуска.", "Настройки, локальные данные, помощь и необязательные напоминания."],
        "tr": ["BT ve siber güvenlik öğrenin, projelerinizi düzenleyin ve teknoloji haberlerini takip edin.", "Bir öğrenme yolu seçin, dersi okuyun ve soruyu yanıtlayın.", "Görev oluşturun, hedefinizi yazın ve bitirdiğinizde tamamlandı olarak işaretleyin.", "Dünya haberlerini tarih ve doğrulanmış kaynaklarıyla okuyun.", "Kod yapıştırın veya örnek deneyin: yerel kurallar kodu çalıştırmadan açıklar.", "Ayarlar, yerel veriler, yardım ve isteğe bağlı hatırlatmalar."],
        "vi": ["Học CNTT và an ninh mạng, quản lý dự án và theo dõi tin công nghệ.", "Chọn lộ trình, đọc bài học và trả lời câu hỏi.", "Tạo nhiệm vụ, ghi mục tiêu và đánh dấu khi hoàn thành.", "Đọc tin thế giới kèm ngày và nguồn đã kiểm chứng.", "Dán mã hoặc thử ví dụ: quy tắc cục bộ giải thích mà không chạy mã.", "Tìm cài đặt, dữ liệu cục bộ, trợ giúp và nhắc nhở tùy chọn."],
        "zh-Hans": ["学习信息技术和网络安全，管理项目并了解科技新闻。", "选择学习路径，阅读课程并回答问题。", "创建任务，记录目标，完成后标记。", "阅读全球新闻、查看日期和经核实的来源。", "粘贴代码或试用示例：本地规则解释代码而不执行。", "查看设置、本地数据、帮助和可选提醒。"]
    ]
}

struct NativeProductStartCard: View {
    let language: NativeShellLocale
    let open: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(NativeProductGuideCopy.purpose(language.identifier))
                .font(.title3.weight(.semibold))
                .foregroundStyle(VEKAIDTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("native-product-purpose")
            Button(action: open) {
                Label(NativeOnboarding.guideTitle(language.identifier), systemImage: "play.circle")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .vekaidSystemAction(emphasis: .quiet)
            .accessibilityIdentifier("native-product-guide-open")
        }
        .padding(.vertical, 8)
    }
}

struct NativeProductGuide: View {
    let language: NativeShellLocale
    let open: (NativeProductGuideDestination) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            NativeProductCanvas {
                Text(NativeProductGuideCopy.purpose(language.identifier))
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native-guide-headline")
                ForEach(NativeProductGuideDestination.allCases, id: \.self) { destination in
                    Button { open(destination) } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: destination.icon)
                                .font(.title2)
                                .frame(width: 32)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(destination.title(language)).font(.headline)
                                Text(NativeProductGuideCopy.instruction(destination, language.identifier))
                                    .font(.subheadline)
                                    .foregroundStyle(VEKAIDTheme.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.forward").accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .padding(.vertical, 8)
                        .foregroundStyle(VEKAIDTheme.ink)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("native-product-guide-" + destination.rawValue)
                    Divider()
                }
            }
            .navigationTitle(NativeOnboarding.guideTitle(language.identifier))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NativeOnboarding.text(.skip, locale: language.identifier)) { dismiss() }
                        .accessibilityIdentifier("native-product-guide-close")
                }
            }
        }
        .accessibilityIdentifier("native-guide-content")
    }
}
