import Foundation

/// A one-time local acknowledgement; the chosen goal is used only for routing.
enum NativeOnboarding {
    static let completedKey = "vekaid.native.onboarding.v1.completed"

    enum Goal: Int, CaseIterable {
        case skills, cybersecurity, projects, computer, agents, news

        var destination: Destination {
            switch self {
            case .skills: return .academy
            case .cybersecurity: return .academySecurity
            case .projects: return .work
            case .computer: return .live
            case .agents: return .agents
            case .news: return .briefing
            }
        }

        var icon: String {
            switch self {
            case .skills: return "graduationcap"
            case .cybersecurity: return "shield.lefthalf.filled"
            case .projects: return "briefcase"
            case .computer: return "antenna.radiowaves.left.and.right"
            case .agents: return "person.2"
            case .news: return "newspaper"
            }
        }
    }

    enum Destination: Equatable {
        case home, academy, academySecurity, work, live, agents, briefing
    }

    static func finish(_ goal: Goal?) -> Destination { goal?.destination ?? .home }

    // Existing 23.50.1 stable IDs: auth, input, secrets, IAM, Zero Trust, MFA,
    // detection/compliance, introductory CIA and incident response.
    private static let cybersecurityLessons: Set<Int> = [5, 6, 7, 9, 25, 26, 27, 31, 32]

    static func isCybersecurityLesson(_ id: Int) -> Bool { cybersecurityLessons.contains(id) }

    static func guideTitle(_ locale: String) -> String {
        let translations = [
            "fr": "Découvrir VEKAID", "en": "Explore VEKAID", "ar": "استكشف VEKAID",
            "de": "VEKAID entdecken", "es": "Descubrir VEKAID", "hi": "VEKAID को जानें",
            "id": "Jelajahi VEKAID", "it": "Scopri VEKAID", "ja": "VEKAID ガイド",
            "ko": "VEKAID 둘러보기", "nl": "Ontdek VEKAID", "pt": "Conhecer VEKAID",
            "ru": "Знакомство с VEKAID", "tr": "VEKAID'i keşfet", "vi": "Khám phá VEKAID",
            "zh-Hans": "探索 VEKAID"
        ]
        return translations[locale] ?? translations["en"]!
    }

    enum TextKey: Int, CaseIterable {
        case headline, description, explore, choose, question, optional, skip, back
    }

    static func text(_ key: TextKey, locale: String) -> String {
        copy(locale)[key.rawValue]
    }

    static func title(_ goal: Goal, locale: String) -> String {
        copy(locale)[TextKey.allCases.count + goal.rawValue]
    }

    static func hasCompleteCopy(_ locale: String) -> Bool {
        guard let row = labels[locale],
              row.count == TextKey.allCases.count + Goal.allCases.count else { return false }
        return row.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static func copy(_ locale: String) -> [String] {
        labels[locale] ?? labels["fr"] ?? []
    }

    private static let labels: [String: [String]] = [
        "fr": [
            "Un espace pour apprendre et agir",
            "Développez vos compétences, retrouvez vos missions et suivez votre environnement informatique au même endroit.",
            "Explorer sans compte", "Choisir un objectif", "Que voulez-vous faire en premier ?",
            "Ce choix est facultatif. Il ouvre un espace sans modifier vos données.", "Passer", "Retour",
            "Développer ses compétences informatiques", "Apprendre la cybersécurité", "Gérer ses projets",
            "Superviser son environnement informatique", "Organiser ses agents IA", "Suivre l’actualité technologique"
        ],
        "en": [
            "A place to learn and get things done", "Build your skills, find your missions and monitor your setup in one place.",
            "Explore without an account", "Choose a goal", "What would you like to do first?",
            "This is optional. Your choice opens a section without changing your data.", "Skip", "Back",
            "Build IT skills", "Learn cybersecurity", "Manage projects", "Monitor your IT setup",
            "Organize AI agents", "Keep up with tech news"
        ],
        "ar": [
            "مساحة للتعلّم والعمل", "طوّر مهاراتك، واعثر على مهامك، وتابع بيئتك التقنية في مكان واحد.",
            "استكشف دون حساب", "اختر هدفًا", "ما الذي تريد القيام به أولًا؟",
            "هذا الاختيار اختياري ويفتح قسمًا دون تغيير بياناتك.", "تخطَّ", "رجوع",
            "تطوير المهارات التقنية", "تعلّم الأمن السيبراني", "إدارة المشاريع", "مراقبة البيئة التقنية",
            "تنظيم وكلاء الذكاء الاصطناعي", "متابعة أخبار التقنية"
        ],
        "de": [
            "Ein Ort zum Lernen und Arbeiten", "Entwickle deine Fähigkeiten, finde deine Aufgaben und behalte deine IT-Umgebung im Blick.",
            "Ohne Konto erkunden", "Ziel auswählen", "Was möchtest du zuerst tun?",
            "Die Auswahl ist freiwillig und öffnet einen Bereich, ohne deine Daten zu ändern.", "Überspringen", "Zurück",
            "IT-Kenntnisse ausbauen", "Cybersicherheit lernen", "Projekte verwalten", "IT-Umgebung überwachen",
            "KI-Agenten organisieren", "Techniknachrichten verfolgen"
        ],
        "es": [
            "Un espacio para aprender y actuar", "Desarrolla tus habilidades, encuentra tus misiones y supervisa tu entorno informático en un solo lugar.",
            "Explorar sin cuenta", "Elegir un objetivo", "¿Qué quieres hacer primero?",
            "La elección es opcional: abre una sección sin cambiar tus datos.", "Omitir", "Volver",
            "Desarrollar habilidades informáticas", "Aprender ciberseguridad", "Gestionar proyectos",
            "Supervisar el entorno informático", "Organizar agentes de IA", "Seguir la actualidad tecnológica"
        ],
        "hi": [
            "सीखने और काम करने की एक जगह", "अपने कौशल बेहतर करें, अपने काम देखें और अपने आईटी परिवेश पर एक ही जगह नज़र रखें।",
            "खाते के बिना देखें", "लक्ष्य चुनें", "आप पहले क्या करना चाहेंगे?",
            "यह विकल्प ज़रूरी नहीं है। यह आपका डेटा बदले बिना एक अनुभाग खोलता है।", "छोड़ें", "वापस",
            "आईटी कौशल बढ़ाएँ", "साइबर सुरक्षा सीखें", "परियोजनाएँ सँभालें", "आईटी परिवेश की निगरानी करें",
            "एआई एजेंट व्यवस्थित करें", "तकनीकी समाचार देखें"
        ],
        "id": [
            "Ruang untuk belajar dan bekerja", "Tingkatkan keterampilan, temukan misi, dan pantau lingkungan TI di satu tempat.",
            "Jelajahi tanpa akun", "Pilih tujuan", "Apa yang ingin Anda lakukan terlebih dahulu?",
            "Pilihan ini opsional dan membuka bagian tanpa mengubah data Anda.", "Lewati", "Kembali",
            "Kembangkan keterampilan TI", "Pelajari keamanan siber", "Kelola proyek", "Pantau lingkungan TI",
            "Atur agen AI", "Ikuti berita teknologi"
        ],
        "it": [
            "Uno spazio per imparare e agire", "Sviluppa le tue competenze, trova le tue missioni e monitora il tuo ambiente informatico in un unico posto.",
            "Esplora senza account", "Scegli un obiettivo", "Cosa vuoi fare per prima cosa?",
            "La scelta è facoltativa e apre una sezione senza modificare i tuoi dati.", "Salta", "Indietro",
            "Sviluppare competenze informatiche", "Imparare la sicurezza informatica", "Gestire i progetti",
            "Monitorare l’ambiente informatico", "Organizzare gli agenti IA", "Seguire le notizie tecnologiche"
        ],
        "ja": [
            "学びと作業をひとつの場所で", "スキルを伸ばし、ミッションを見つけ、IT 環境をひとつの場所で確認できます。",
            "アカウントなしで見る", "目標を選ぶ", "最初に何をしたいですか？",
            "選択は任意です。データを変更せずに該当の画面を開きます。", "スキップ", "戻る",
            "IT スキルを伸ばす", "サイバーセキュリティを学ぶ", "プロジェクトを管理する",
            "IT 環境を監視する", "AI エージェントを整理する", "テクノロジーのニュースを追う"
        ],
        "ko": [
            "배우고 실행하는 공간", "한곳에서 역량을 키우고, 미션을 확인하고, IT 환경을 살펴보세요.",
            "계정 없이 둘러보기", "목표 선택", "무엇을 먼저 하고 싶으세요?",
            "선택은 필수가 아니며 데이터를 변경하지 않고 해당 화면을 엽니다.", "건너뛰기", "뒤로",
            "IT 역량 키우기", "사이버 보안 배우기", "프로젝트 관리", "IT 환경 모니터링",
            "AI 에이전트 정리", "기술 뉴스 확인"
        ],
        "nl": [
            "Een plek om te leren en te werken", "Ontwikkel je vaardigheden, vind je missies en volg je IT-omgeving op één plek.",
            "Verkennen zonder account", "Kies een doel", "Wat wil je eerst doen?",
            "Kiezen is optioneel en opent een onderdeel zonder je gegevens te wijzigen.", "Overslaan", "Terug",
            "IT-vaardigheden ontwikkelen", "Cyberbeveiliging leren", "Projecten beheren", "Je IT-omgeving bewaken",
            "AI-agenten organiseren", "Technologienieuws volgen"
        ],
        "pt": [
            "Um espaço para aprender e agir", "Desenvolva competências, encontre suas missões e monitore seu ambiente de TI no mesmo lugar.",
            "Explorar sem conta", "Escolher um objetivo", "O que você quer fazer primeiro?",
            "A escolha é opcional e abre uma seção sem alterar seus dados.", "Pular", "Voltar",
            "Desenvolver competências de TI", "Aprender cibersegurança", "Gerenciar projetos", "Monitorar o ambiente de TI",
            "Organizar agentes de IA", "Acompanhar notícias de tecnologia"
        ],
        "ru": [
            "Пространство для учёбы и работы", "Развивайте навыки, находите задачи и следите за своей ИТ-средой в одном месте.",
            "Продолжить без аккаунта", "Выбрать цель", "Чем хотите заняться в первую очередь?",
            "Выбор необязателен: он открывает раздел и не меняет ваши данные.", "Пропустить", "Назад",
            "Развивать навыки в ИТ", "Изучать кибербезопасность", "Управлять проектами", "Следить за ИТ-средой",
            "Организовать ИИ-агентов", "Следить за новостями технологий"
        ],
        "tr": [
            "Öğrenmek ve çalışmak için bir alan", "Becerilerinizi geliştirin, görevlerinizi bulun ve BT ortamınızı tek yerden izleyin.",
            "Hesap olmadan keşfet", "Hedef seç", "Önce ne yapmak istersiniz?",
            "Seçim isteğe bağlıdır ve verilerinizi değiştirmeden bir bölüm açar.", "Atla", "Geri",
            "BT becerilerini geliştirmek", "Siber güvenlik öğrenmek", "Projeleri yönetmek", "BT ortamını izlemek",
            "Yapay zekâ ajanlarını düzenlemek", "Teknoloji haberlerini takip etmek"
        ],
        "vi": [
            "Một nơi để học và làm việc", "Phát triển kỹ năng, tìm nhiệm vụ và theo dõi môi trường CNTT của bạn ở cùng một nơi.",
            "Khám phá không cần tài khoản", "Chọn mục tiêu", "Bạn muốn làm gì trước?",
            "Lựa chọn này không bắt buộc và chỉ mở một mục mà không thay đổi dữ liệu của bạn.", "Bỏ qua", "Quay lại",
            "Phát triển kỹ năng CNTT", "Học an ninh mạng", "Quản lý dự án", "Giám sát môi trường CNTT",
            "Tổ chức tác nhân AI", "Theo dõi tin công nghệ"
        ],
        "zh-Hans": [
            "在一个空间学习与行动", "在同一处提升技能、查看任务并监控你的 IT 环境。",
            "无需账户即可探索", "选择目标", "你想先做什么？",
            "此选择并非必需，只会打开相关页面，不会更改你的数据。", "跳过", "返回",
            "提升 IT 技能", "学习网络安全", "管理项目", "监控 IT 环境", "组织 AI 智能体", "关注科技资讯"
        ]
    ]
}
