import Foundation

/// Localized UI strings, not translations of user content or remote briefing articles.
enum NativeShellKey: Int, CaseIterable {
    case home, work, academy, intel, you, today, missionControl, quickAccess
    case openWork, openAcademy, openIntel, readBriefing, openWorkspace
    case activeMissions, storageUnavailable, loadingMissions
    case language, systemLanguage, languageCoverage, accessibility, reduceMotion
    case systemReduceMotion, data, workspaceMigration, separateStorage
}

struct NativeShellLocale: Equatable {
    /// Share the previous Academy preference rather than reset an existing user's selection.
    static let preferenceKey = "vekaid.native.academy.locale.v1"
    static let supported = ["fr", "en", "ar", "de", "es", "hi", "id", "it",
                            "ja", "ko", "nl", "pt", "ru", "tr", "vi", "zh-Hans"]
    let identifier: String
    var locale: Locale { Locale(identifier: identifier) }
    var isRightToLeft: Bool { identifier == "ar" }

    private init(identifier: String) { self.identifier = identifier }

    static func resolve(_ selection: String, systemIdentifier: String) -> Self {
        if let match = supported.first(where: { $0.caseInsensitiveCompare(selection) == .orderedSame }) {
            return Self(identifier: match)
        }
        let parts = systemIdentifier.replacingOccurrences(of: "_", with: "-")
            .lowercased().split(separator: "-")
        if parts.first == "zh" {
            let traditional = ["hant", "hk", "tw", "mo"].contains(where: parts.contains)
            return Self(identifier: traditional ? "fr" : "zh-Hans")
        }
        let primary = parts.first.map(String.init) ?? ""
        return Self(identifier: supported.contains(primary) ? primary : "fr")
    }

    static func name(_ code: String) -> String {
        let own = Locale(identifier: code)
        return own.localizedString(forIdentifier: code) ?? code
    }

    func text(_ key: NativeShellKey) -> String {
        let row = Self.copy[identifier] ?? Self.french
        return row.indices.contains(key.rawValue) ? row[key.rawValue] : Self.french[key.rawValue]
    }

    func activeMissionCount(_ count: Int) -> String {
        let format = NumberFormatter()
        format.locale = locale
        format.numberStyle = .decimal
        let formatted = format.string(from: NSNumber(value: count)) ?? String(count)
        // Keep the numeric run isolated from the surrounding RTL punctuation.
        return text(.activeMissions) + (identifier == "zh-Hans" ? "：" : ": ") + "\u{2068}" + formatted + "\u{2069}"
    }

    static func hasCompleteShellCopy(_ code: String) -> Bool {
        guard let row = copy[code], row.count == NativeShellKey.allCases.count else { return false }
        return row.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static let french = [
        "Accueil", "Travail", "Académie", "Veille", "Profil", "Aujourd’hui", "Contrôle des missions", "Accès rapide",
        "Ouvrir l’espace de travail", "Ouvrir l’Académie", "Ouvrir le suivi en direct", "Lire le bulletin", "Ouvrir le Workspace",
        "Missions actives", "Stockage indisponible", "Lecture des missions locales",
        "Langue", "Langue de l’iPhone", "S’applique à l’accueil, à la navigation et à l’Académie. Certains écrans et contenus gardent leur langue d’origine.",
        "Accessibilité", "Réduire les animations dans VEKAID", "La réduction des animations d’iOS reste prioritaire.",
        "Données", "Workspace et migration", "Safari et l’app utilisent des stockages distincts. L’import ne supprime pas les données du web."
    ]

    // Curated native strings derived from the meaning of the web labels. Do not copy corrupted
    // machine-generated web literals. The row ordering is checked by tests.
    private static let copy: [String: [String]] = [
        "fr": french,
        "en": [
            "Home", "Work", "Academy", "Intel", "Profile", "Today", "Mission Control", "Quick access",
            "Open Work", "Open Academy", "Open Live Intelligence", "Read the briefing", "Open Workspace",
            "Active missions", "Storage unavailable", "Reading local missions",
            "Language", "iPhone language", "Applies to Home, navigation and Academy. Some screens and content keep their original language.",
            "Accessibility", "Reduce motion in VEKAID", "The iOS Reduce Motion setting takes priority.",
            "Data", "Workspace and migration", "Safari and the app store data separately. Importing does not remove web data."
        ],
        "ar": [
            "الرئيسية", "العمل", "الأكاديمية", "المتابعة", "الملف الشخصي", "اليوم", "إدارة المهام", "وصول سريع",
            "فتح قسم العمل", "فتح الأكاديمية", "فتح المتابعة المباشرة", "قراءة الموجز", "فتح مساحة العمل",
            "المهام النشطة", "التخزين غير متاح", "قراءة المهام المحلية",
            "اللغة", "لغة iPhone", "يسري على الرئيسية والتنقل والأكاديمية. تحتفظ بعض الشاشات والمحتويات بلغتها الأصلية.",
            "تسهيلات الاستخدام", "تقليل الحركة في VEKAID", "لإعداد تقليل الحركة في iOS الأولوية.",
            "البيانات", "مساحة العمل ونقل البيانات", "يخزّن Safari والتطبيق البيانات بشكل منفصل. لا يحذف الاستيراد بيانات الويب."
        ],
        "de": [
            "Start", "Arbeit", "Akademie", "Lagebild", "Profil", "Heute", "Aufgabenübersicht", "Schnellzugriff",
            "Arbeit öffnen", "Akademie öffnen", "Live-Übersicht öffnen", "Briefing lesen", "Arbeitsbereich öffnen",
            "Aktive Aufgaben", "Speicher nicht verfügbar", "Lokale Aufgaben werden gelesen",
            "Sprache", "Sprache des iPhone", "Gilt für Start, Navigation und Akademie. Manche Ansichten und Inhalte behalten ihre Originalsprache.",
            "Bedienungshilfen", "Bewegung in VEKAID reduzieren", "Die iOS-Einstellung „Bewegung reduzieren“ hat Vorrang.",
            "Daten", "Arbeitsbereich und Migration", "Safari und die App speichern getrennt. Beim Import werden keine Webdaten gelöscht."
        ],
        "es": [
            "Inicio", "Trabajo", "Academia", "Seguimiento", "Perfil", "Hoy", "Control de misiones", "Acceso rápido",
            "Abrir Trabajo", "Abrir la Academia", "Abrir seguimiento en directo", "Leer el boletín", "Abrir el espacio de trabajo",
            "Misiones activas", "Almacenamiento no disponible", "Leyendo las misiones locales",
            "Idioma", "Idioma del iPhone", "Se aplica a Inicio, la navegación y la Academia. Algunas pantallas y contenidos conservan su idioma original.",
            "Accesibilidad", "Reducir el movimiento en VEKAID", "El ajuste de iOS para reducir el movimiento tiene prioridad.",
            "Datos", "Espacio de trabajo y migración", "Safari y la aplicación guardan los datos por separado. La importación no borra los datos web."
        ],
        "hi": [
            "होम", "कार्य", "अकादमी", "निगरानी", "प्रोफ़ाइल", "आज", "मिशन नियंत्रण", "त्वरित पहुँच",
            "कार्य खोलें", "अकादमी खोलें", "लाइव निगरानी खोलें", "बुलेटिन पढ़ें", "कार्यस्थान खोलें",
            "सक्रिय मिशन", "स्टोरेज उपलब्ध नहीं है", "स्थानीय मिशन पढ़े जा रहे हैं",
            "भाषा", "iPhone की भाषा", "होम, नेविगेशन और अकादमी पर लागू होता है। कुछ स्क्रीन और सामग्री अपनी मूल भाषा में रहती हैं।",
            "सुलभता", "VEKAID में एनिमेशन कम करें", "गतिविधि कम करने वाली iOS सेटिंग को प्राथमिकता मिलती है।",
            "डेटा", "कार्यस्थान और डेटा स्थानांतरण", "Safari और ऐप अलग-अलग डेटा रखते हैं। आयात करने से वेब डेटा नहीं मिटता।"
        ],
        "id": [
            "Beranda", "Pekerjaan", "Akademi", "Pantauan", "Profil", "Hari ini", "Kendali misi", "Akses cepat",
            "Buka Pekerjaan", "Buka Akademi", "Buka pantauan langsung", "Baca buletin", "Buka ruang kerja",
            "Misi aktif", "Penyimpanan tidak tersedia", "Membaca misi lokal",
            "Bahasa", "Bahasa iPhone", "Berlaku untuk Beranda, navigasi, dan Akademi. Beberapa layar dan konten tetap memakai bahasa aslinya.",
            "Aksesibilitas", "Kurangi gerakan di VEKAID", "Pengaturan Kurangi Gerakan pada iOS diutamakan.",
            "Data", "Ruang kerja dan migrasi", "Safari dan aplikasi menyimpan data secara terpisah. Impor tidak menghapus data web."
        ],
        "it": [
            "Home", "Lavoro", "Accademia", "Monitoraggio", "Profilo", "Oggi", "Controllo missioni", "Accesso rapido",
            "Apri Lavoro", "Apri Accademia", "Apri il monitoraggio in tempo reale", "Leggi il bollettino", "Apri lo spazio di lavoro",
            "Missioni attive", "Archivio non disponibile", "Lettura delle missioni locali",
            "Lingua", "Lingua dell’iPhone", "Vale per Home, navigazione e Accademia. Alcune schermate e contenuti restano nella lingua originale.",
            "Accessibilità", "Riduci le animazioni in VEKAID", "L’impostazione di iOS per ridurre le animazioni ha la precedenza.",
            "Dati", "Spazio di lavoro e migrazione", "Safari e l’app archiviano i dati separatamente. L’importazione non elimina i dati web."
        ],
        "ja": [
            "ホーム", "作業", "学習", "情報", "プロフィール", "今日", "ミッション管理", "クイックアクセス",
            "作業を開く", "学習を開く", "ライブ監視を開く", "ブリーフィングを読む", "ワークスペースを開く",
            "進行中のミッション", "ストレージを利用できません", "端末内のミッションを読み込み中",
            "言語", "iPhoneの言語", "ホーム、ナビゲーション、学習に適用されます。一部の画面やコンテンツは元の言語で表示されます。",
            "アクセシビリティ", "VEKAIDの動きを減らす", "iOSの「視差効果を減らす」設定が優先されます。",
            "データ", "ワークスペースと移行", "Safariとアプリの保存領域は別です。読み込みによってWebのデータが削除されることはありません。"
        ],
        "ko": [
            "홈", "작업", "아카데미", "정보", "프로필", "오늘", "미션 관리", "빠른 접근",
            "작업 열기", "아카데미 열기", "실시간 모니터링 열기", "브리핑 읽기", "작업 공간 열기",
            "진행 중인 미션", "저장 공간을 사용할 수 없음", "기기의 미션을 읽는 중",
            "언어", "iPhone 언어", "홈, 탐색 메뉴, 아카데미에 적용됩니다. 일부 화면과 콘텐츠는 원래 언어로 표시됩니다.",
            "손쉬운 사용", "VEKAID에서 동작 줄이기", "iOS의 동작 줄이기 설정이 우선합니다.",
            "데이터", "작업 공간 및 이전", "Safari와 앱은 데이터를 별도로 저장합니다. 가져오기를 해도 웹 데이터가 삭제되지 않습니다."
        ],
        "nl": [
            "Start", "Werk", "Academie", "Inzicht", "Profiel", "Vandaag", "Missiebeheer", "Snelle toegang",
            "Open Werk", "Open de Academie", "Open live monitoring", "Lees de briefing", "Open de werkruimte",
            "Actieve missies", "Opslag niet beschikbaar", "Lokale missies lezen",
            "Taal", "iPhone-taal", "Geldt voor Start, navigatie en Academie. Sommige schermen en inhoud behouden hun oorspronkelijke taal.",
            "Toegankelijkheid", "Verminder beweging in VEKAID", "De iOS-instelling ‘Verminder beweging’ heeft voorrang.",
            "Gegevens", "Werkruimte en migratie", "Safari en de app slaan gegevens apart op. Bij importeren worden geen webgegevens verwijderd."
        ],
        "pt": [
            "Início", "Trabalho", "Academia", "Acompanhamento", "Perfil", "Hoje", "Gestão de missões", "Acesso rápido",
            "Abrir Trabalho", "Abrir Academia", "Abrir acompanhamento ao vivo", "Ler o boletim", "Abrir espaço de trabalho",
            "Missões ativas", "Armazenamento indisponível", "A ler as missões locais",
            "Idioma", "Idioma do iPhone", "Aplica-se ao Início, à navegação e à Academia. Alguns ecrãs e conteúdos mantêm o idioma original.",
            "Acessibilidade", "Reduzir movimento no VEKAID", "A definição de movimento reduzido do iOS tem prioridade.",
            "Dados", "Espaço de trabalho e migração", "O Safari e a aplicação guardam dados separadamente. A importação não elimina dados da web."
        ],
        "ru": [
            "Главная", "Работа", "Академия", "Сводка", "Профиль", "Сегодня", "Управление задачами", "Быстрый доступ",
            "Открыть раздел «Работа»", "Открыть Академию", "Открыть мониторинг в реальном времени", "Читать бюллетень", "Открыть рабочую область",
            "Активные задачи", "Хранилище недоступно", "Чтение локальных задач",
            "Язык", "Язык iPhone", "Применяется к главной странице, навигации и Академии. Некоторые экраны и материалы сохраняют исходный язык.",
            "Универсальный доступ", "Уменьшить движение в VEKAID", "Настройка iOS «Уменьшение движения» имеет приоритет.",
            "Данные", "Рабочая область и перенос данных", "Safari и приложение хранят данные отдельно. Импорт не удаляет данные сайта."
        ],
        "tr": [
            "Ana sayfa", "İş", "Akademi", "İzleme", "Profil", "Bugün", "Görev yönetimi", "Hızlı erişim",
            "İş bölümünü aç", "Akademiyi aç", "Canlı izlemeyi aç", "Bülteni oku", "Çalışma alanını aç",
            "Etkin görevler", "Depolama kullanılamıyor", "Yerel görevler okunuyor",
            "Dil", "iPhone dili", "Ana sayfa, gezinme ve Akademi için geçerlidir. Bazı ekranlar ve içerikler özgün dilinde kalır.",
            "Erişilebilirlik", "VEKAID’de hareketi azalt", "iOS’un Hareketi Azalt ayarı önceliklidir.",
            "Veriler", "Çalışma alanı ve veri aktarımı", "Safari ve uygulama verileri ayrı saklar. İçe aktarma web verilerini silmez."
        ],
        "vi": [
            "Trang chủ", "Công việc", "Học viện", "Theo dõi", "Hồ sơ", "Hôm nay", "Quản lý nhiệm vụ", "Truy cập nhanh",
            "Mở Công việc", "Mở Học viện", "Mở theo dõi trực tiếp", "Đọc bản tin", "Mở không gian làm việc",
            "Nhiệm vụ đang thực hiện", "Không thể truy cập bộ nhớ", "Đang đọc nhiệm vụ trên thiết bị",
            "Ngôn ngữ", "Ngôn ngữ iPhone", "Áp dụng cho trang chủ, điều hướng và Học viện. Một số màn hình và nội dung giữ nguyên ngôn ngữ gốc.",
            "Trợ năng", "Giảm chuyển động trong VEKAID", "Ưu tiên cài đặt Giảm chuyển động của iOS.",
            "Dữ liệu", "Không gian làm việc và chuyển dữ liệu", "Safari và ứng dụng lưu dữ liệu riêng. Nhập dữ liệu không xóa dữ liệu web."
        ],
        "zh-Hans": [
            "首页", "工作", "学院", "情报", "个人资料", "今天", "任务中心", "快速访问",
            "打开工作页面", "打开学院", "打开实时监控", "阅读简报", "打开工作区",
            "进行中的任务", "无法访问存储", "正在读取本地任务",
            "语言", "iPhone 语言", "适用于首页、导航和学院。部分页面和内容仍以原语言显示。",
            "辅助功能", "减少 VEKAID 动效", "优先遵循 iOS 的“减弱动态效果”设置。",
            "数据", "工作区与数据迁移", "Safari 与应用分别存储数据。导入不会删除网页数据。"
        ]
    ]
}
