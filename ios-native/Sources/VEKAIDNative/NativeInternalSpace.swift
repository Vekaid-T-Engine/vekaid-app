import Foundation

/// Separates the commercial VEKAID experience (perimeter A of the owner directive of
/// 7 December 2026) from the VEKAID team's internal tools (perimeter B: Guardian, agent
/// observations, AI service availability, security evidence of the Web build, engineering
/// playbook) and from the owner's own projects (perimeter C: projects and agents catalogue,
/// GitHub workspace snapshot, work board of the owner's pull requests).
///
/// Hidden by default. This only organizes what is shown: it is not access control. The data
/// behind these screens is already public in the VEKAID repository; real per-account
/// separation needs accounts (see ios-native/ACCOUNTS-ARCHITECTURE-DECISION.md).
enum NativeInternalSpace {
    static let preferenceKey = "vekaid.native.internalSpace.v1"

    /// Commands of the palette that open an internal or owner-only screen.
    static let internalCommands: Set<NativeCommand> = [.security, .guardian, .ecosystem, .github, .playbook, .projects, .agents]

    /// Only the internal app (com.vekaid.app.internal) installs the owner-space data. In the
    /// commercial app this is false: the setting does not exist and nothing internal is shown,
    /// whatever a stored or injected preference says.
    static var isAvailable: Bool { NativeInternalResources.isInstalled }

    /// The one gate for every internal row: the setting is on AND this is the internal app.
    static func isOn(_ stored: Bool) -> Bool { stored && isAvailable }

    /// Veille routes that open an internal or owner-only screen.
    static let internalRoutes: Set<NativeIntelligenceRoute> = [.guardian, .security, .ecosystem, .github, .claude, .availability]

    static func allows(_ route: NativeIntelligenceRoute, internalSpace: Bool) -> Bool {
        isOn(internalSpace) || !internalRoutes.contains(route)
    }

    static func isVisible(_ command: NativeCommand, internalSpace: Bool) -> Bool {
        isOn(internalSpace) || !internalCommands.contains(command)
    }

    /// First-launch goals: "agents" opens the owner's agent catalogue, so a new user never sees it.
    static func onboardingGoals(internalSpace: Bool) -> [NativeOnboarding.Goal] {
        NativeOnboarding.Goal.allCases.filter { isOn(internalSpace) || $0 != .agents }
    }

    static func title(_ locale: String) -> String { copy(locale).title }
    static func footnote(_ locale: String) -> String { copy(locale).note }
    static func hasCopy(_ locale: String) -> Bool { labels[locale] != nil }

    private static func copy(_ locale: String) -> (title: String, note: String) {
        labels[locale] ?? labels["en"]!
    }

    private static let labels: [String: (title: String, note: String)] = [
        "fr": ("Espace interne VEKAID",
               "Outils de l’équipe VEKAID : Guardian, projets et agents, tableau des travaux, instantané GitHub, observations des agents. Masqués par défaut. Ce réglage organise l’affichage ; ce n’est pas un contrôle d’accès."),
        "en": ("VEKAID internal space",
               "VEKAID team tools: Guardian, projects and agents, work board, GitHub snapshot, agent observations. Hidden by default. This setting organizes the display; it is not access control."),
        "de": ("Interner VEKAID-Bereich",
               "Werkzeuge des VEKAID-Teams: Guardian, Projekte und Agenten, Arbeitsübersicht, GitHub-Momentaufnahme, Agentenbeobachtungen. Standardmäßig ausgeblendet. Diese Einstellung ordnet die Anzeige; sie ist keine Zugriffskontrolle."),
        "es": ("Espacio interno de VEKAID",
               "Herramientas del equipo VEKAID: Guardian, proyectos y agentes, tablero de trabajos, instantánea de GitHub, observaciones de agentes. Ocultas por defecto. Este ajuste organiza la visualización; no es un control de acceso."),
        "it": ("Spazio interno VEKAID",
               "Strumenti del team VEKAID: Guardian, progetti e agenti, bacheca dei lavori, istantanea GitHub, osservazioni degli agenti. Nascosti per impostazione predefinita. Questa impostazione organizza la visualizzazione; non è un controllo di accesso."),
        "pt": ("Espaço interno VEKAID",
               "Ferramentas da equipa VEKAID: Guardian, projetos e agentes, quadro de trabalhos, instantâneo do GitHub, observações dos agentes. Ocultas por predefinição. Esta definição organiza a apresentação; não é um controlo de acesso."),
        "nl": ("Interne VEKAID-ruimte",
               "Hulpmiddelen van het VEKAID-team: Guardian, projecten en agents, werkoverzicht, GitHub-momentopname, agentobservaties. Standaard verborgen. Deze instelling ordent de weergave; het is geen toegangscontrole."),
        "id": ("Ruang internal VEKAID",
               "Alat tim VEKAID: Guardian, proyek dan agen, papan kerja, cuplikan GitHub, pengamatan agen. Disembunyikan secara bawaan. Pengaturan ini mengatur tampilan; ini bukan kontrol akses."),
        "tr": ("VEKAID iç alanı",
               "VEKAID ekibinin araçları: Guardian, projeler ve ajanlar, iş panosu, GitHub anlık görüntüsü, ajan gözlemleri. Varsayılan olarak gizlidir. Bu ayar görünümü düzenler; erişim denetimi değildir."),
        "vi": ("Không gian nội bộ VEKAID",
               "Công cụ của nhóm VEKAID: Guardian, dự án và tác tử, bảng công việc, ảnh chụp GitHub, quan sát tác tử. Ẩn theo mặc định. Cài đặt này chỉ sắp xếp phần hiển thị; đây không phải là kiểm soát truy cập."),
        "ru": ("Внутреннее пространство VEKAID",
               "Инструменты команды VEKAID: Guardian, проекты и агенты, доска работ, снимок GitHub, наблюдения агентов. По умолчанию скрыты. Этот параметр упорядочивает отображение; это не контроль доступа."),
        "ar": ("المساحة الداخلية لـ VEKAID",
               "أدوات فريق VEKAID: ‏Guardian، المشاريع والوكلاء، لوحة الأعمال، لقطة GitHub، ملاحظات الوكلاء. مخفية افتراضيًا. هذا الإعداد ينظّم العرض فقط، وليس تحكمًا في الوصول."),
        "hi": ("VEKAID आंतरिक स्थान",
               "VEKAID टीम के उपकरण: Guardian, परियोजनाएँ और एजेंट, कार्य बोर्ड, GitHub स्नैपशॉट, एजेंट अवलोकन। डिफ़ॉल्ट रूप से छिपे हुए। यह सेटिंग केवल प्रदर्शन व्यवस्थित करती है; यह पहुँच नियंत्रण नहीं है।"),
        "ja": ("VEKAID 内部スペース",
               "VEKAID チームのツール：Guardian、プロジェクトとエージェント、作業ボード、GitHub スナップショット、エージェントの観察。既定では非表示です。この設定は表示を整理するだけで、アクセス制御ではありません。"),
        "ko": ("VEKAID 내부 공간",
               "VEKAID 팀 도구: Guardian, 프로젝트 및 에이전트, 작업 보드, GitHub 스냅샷, 에이전트 관찰. 기본적으로 숨겨져 있습니다. 이 설정은 표시만 정리하며 접근 제어가 아닙니다."),
        "zh-Hans": ("VEKAID 内部空间",
                    "VEKAID 团队工具：Guardian、项目与智能体、工作看板、GitHub 快照、智能体观察。默认隐藏。此设置仅用于整理显示内容，并非访问控制。"),
    ]
}

/// Where the owner-space data comes from. Empty in the commercial app; the internal app installs
/// the locator of `VEKAIDInternalResources` once, at launch, before any view exists.
public enum NativeInternalResources {
    private static var locate: ((String) -> URL?)?

    public static func install(_ locator: @escaping (String) -> URL?) { locate = locator }
    static func uninstall() { locate = nil }   // tests only
    static var isInstalled: Bool { locate != nil }
    static func url(_ name: String) -> URL? { locate?(name) }
}
