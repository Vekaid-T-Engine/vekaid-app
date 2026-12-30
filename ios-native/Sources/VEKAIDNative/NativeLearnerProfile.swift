import SwiftUI

/// The user's own profile (owner directive, §6: beginner, student, technician, developer, IT
/// professional, moving into cybersecurity). Optional, stored on this device only, inside the
/// active account space (`NativeAccounts.personalKeys`). It guides Home, Academy and Work without changing
/// access or saving work on the learner’s behalf.
enum NativeLearnerProfile: String, CaseIterable, Identifiable {
    case beginner, student, technician, developer, itPro, cyberSwitch

    static let storageKey = "vekaid.native.learnerProfile.v1"
    var id: String { rawValue }

    /// Unknown or empty stored values mean "no profile", never a guess.
    static func stored(_ raw: String) -> Self? { Self(rawValue: raw) }

    /// Client screens only (perimeter A): none of them is an internal command.
    enum Suggestion: String, CaseIterable {
        case academy, academySecurity, certifications, missions, release, live, briefing

        func title(_ language: NativeShellLocale) -> String {
            switch self {
            case .academySecurity: NativeOnboarding.title(.cybersecurity, locale: language.identifier)
            case .academy: NativeCommand.academy.title(language)
            case .certifications: NativeCommand.certifications.title(language)
            case .missions: NativeCommand.missions.title(language)
            case .release: NativeCommand.release.title(language)
            case .live: NativeOnboarding.title(.computer, locale: language.identifier)
            case .briefing: NativeCommand.briefing.title(language)
            }
        }

        var icon: String {
            switch self {
            case .academy: "graduationcap"
            case .academySecurity: "shield.lefthalf.filled"
            case .certifications: "rosette"
            case .missions: "checklist"
            case .release: "shippingbox"
            case .live: "antenna.radiowaves.left.and.right"
            case .briefing: "newspaper"
            }
        }

        /// The command that reaches the same screen; `academySecurity` is the Academy with the
        /// cybersecurity lessons first, as chosen from onboarding.
        var command: NativeCommand {
            switch self {
            case .academy, .academySecurity: .academy
            case .certifications: .certifications
            case .missions: .missions
            case .release: .release
            case .live: .live
            case .briefing: .briefing
            }
        }
    }

    /// Three suggestions per profile, most useful first.
    var suggestions: [Suggestion] {
        switch self {
        case .beginner: [.academy, .briefing, .missions]
        case .student: [.academy, .certifications, .release]
        case .technician: [.live, .academy, .missions]
        case .developer: [.release, .missions, .academySecurity]
        case .itPro: [.live, .academySecurity, .certifications]
        case .cyberSwitch: [.academySecurity, .certifications, .briefing]
        }
    }

    /// Editorial photography is selected from the already approved local assets.
    var briefingEditorialAsset: String {
        switch self {
        case .beginner: "EditorialHumanLearning"
        case .student: "ApprovedStudent"
        case .technician: "EditorialHumanSupport"
        case .developer: "ApprovedKeyboard"
        case .itPro: "EditorialServer"
        case .cyberSwitch: "EditorialArchitecture"
        }
    }

    var academyEditorialAsset: String {
        switch self {
        case .beginner: "EditorialLearning"
        case .student: "ApprovedStudent"
        case .technician: "ApprovedServers"
        case .developer: "EditorialHumanLearning"
        case .itPro: "EditorialHumanSupport"
        case .cyberSwitch: "EditorialArchitecture"
        }
    }


    /// Three starting points for each optional profile. The full catalog stays available.
    var practiceDomainIDs: [String] {
        switch self {
        case .beginner: ["hardware", "support", "networking"]
        case .student: ["data", "database", "data-engineering"]
        case .technician: ["support", "networking", "itsm"]
        case .developer: ["programming", "python", "software-design"]
        case .itPro: ["sre", "virtual", "cloud"]
        case .cyberSwitch: ["security", "identity", "grc"]
        }
    }

    /// Editable drafts, never saved as completed work. No learner data is copied into the examples.
    func project(id: UUID, locale: String) -> Mission {
        func tr(_ french: String, _ english: String) -> String { locale == "fr" ? french : english }
        switch self {
        case .beginner:
            return Mission(id: id,
                title: tr("Créer mon premier guide du PC", "Make my first PC guide"),
                outcome: tr("Expliquer à un proche la différence entre mémoire et stockage.", "Explain the difference between memory and storage to a friend."),
                context: tr("Repérer la mémoire et le disque dans les réglages. Décrire ce qui se passe quand on ouvre un fichier puis qu’on l’enregistre.", "Find memory and disk information in Settings. Describe what happens when you open a file and then save it."),
                constraints: tr("Ne relever aucun numéro de série ni nom de compte.", "Leave out serial numbers and account names."),
                acceptance: tr("Le guide distingue la mémoire du stockage et donne un exemple concret pour chacun.", "The guide distinguishes memory from storage and gives a concrete example of each."),
                tests: tr("Relire les deux exemples sans utiliser de jargon et joindre le texte.", "Read both examples in plain language and attach the text."))
        case .student:
            return Mission(id: id,
                title: tr("Préparer une fiche de révision SQL", "Prepare a SQL study sheet"),
                outcome: tr("Expliquer une requête et vérifier son résultat à la main.", "Explain a query and check its result by hand."),
                context: tr("Inventer trois commandes avec une date et un montant. Écrire une requête qui calcule le total par jour. Dessiner le résultat attendu.", "Invent three orders with dates and amounts. Write a query to total the amounts by day. Sketch the expected result."),
                constraints: tr("Utiliser uniquement des données fictives.", "Use fictional data only."),
                acceptance: tr("La fiche contient le tableau initial, la requête et les totaux vérifiés.", "The sheet contains the input table, query and checked totals."),
                tests: tr("Placer deux commandes le même jour. Vérifier la somme globale avant et après regroupement.", "Put two orders on the same day. Compare the grand total before and after grouping."))
        case .technician:
            return Mission(id: id,
                title: tr("Diagnostiquer une connexion réseau", "Troubleshoot a network connection"),
                outcome: tr("Identifier la cause et confirmer que la connexion fonctionne.", "Identify the cause and confirm connectivity works."),
                context: tr("Un PC de test n’accède plus à Internet. Collecter les symptômes, vérifier la connexion, puis isoler le problème.", "A test PC cannot access the Internet. Collect symptoms, check connectivity, then isolate the issue."),
                constraints: tr("Utiliser uniquement un appareil autorisé. Ne pas désactiver les protections.", "Use only an authorized device. Do not disable protections."),
                acceptance: tr("La connexion est rétablie ou la cause est documentée avec une prochaine action.", "Connectivity is restored or the cause is documented with a next action."),
                tests: tr("Vérifier réseau, adresse IP et résolution DNS via les outils disponibles sur le PC.", "Check network, IP address and DNS resolution using tools available on the PC."))
        case .developer:
            return Mission(id: id,
                title: tr("Tester une fonction Python", "Test a Python function"),
                outcome: tr("Produire une fonction qui calcule une moyenne et traite le cas d’une liste vide.", "Write a function that computes a mean and handles an empty list."),
                context: tr("Définir le résultat attendu avant de coder. Écrire la fonction puis comparer les sorties dans son environnement local.", "Define expected results before coding. Write the function and compare outputs in your local environment."),
                constraints: tr("Travailler sur des nombres fictifs dans un projet de test.", "Use fictional numbers in a test project."),
                acceptance: tr("Les trois cas sont documentés avec les résultats attendus et observés.", "Document all three cases with expected and observed results."),
                tests: tr("Comparer une liste vide, une valeur seule et les valeurs 2 et 5. Conserver les tests avec le code.", "Compare an empty list, a single value and the values 2 and 5. Keep the tests with the code."))
        case .itPro:
            return Mission(id: id,
                title: tr("Répéter une restauration de sauvegarde", "Rehearse a backup restore"),
                outcome: tr("Mesurer la durée de reprise et documenter les écarts.", "Measure recovery time and document gaps."),
                context: tr("Créer des fichiers de test, en faire une sauvegarde et les restaurer dans un répertoire vide distinct. Chronométrer la reprise.", "Create sample files, back them up and restore them to a separate empty directory. Time the recovery."),
                constraints: tr("Utiliser un environnement de test isolé et conserver les originaux.", "Use an isolated test environment and keep the originals."),
                acceptance: tr("Le compte rendu indique la durée mesurée et le résultat de la comparaison.", "The report records elapsed time and comparison results."),
                tests: tr("Comparer le nombre et le contenu des fichiers. Décrire les actions nécessaires en cas d’écart.", "Compare file counts and contents. Describe actions for any discrepancies."))
        case .cyberSwitch:
            return Mission(id: id,
                title: tr("Construire une matrice des accès", "Build an access matrix"),
                outcome: tr("Justifier les droits minimaux pour deux rôles fictifs.", "Justify the minimum permissions for two fictional roles."),
                context: tr("Comparer les besoins d’un lecteur et d’un éditeur sur un dossier de formation. Tracer les actions permises pour chacun.", "Compare reader and editor needs in a training folder. Map permitted actions for each role."),
                constraints: tr("Rester sur papier. Ne modifier aucun compte ni droit réel.", "Keep this a paper exercise. Do not modify real accounts or permissions."),
                acceptance: tr("Chaque accès accordé est justifié. Les refus attendus sont explicites.", "Each granted permission has a reason. Expected denials are explicit."),
                tests: tr("Vérifier dans la matrice qui peut consulter, modifier ou supprimer un document. Joindre la grille commentée.", "Check who can read, edit or delete a document in the matrix. Attach the annotated table."))
        }
    }

    /// A second practical project for each role; all fields remain editable.
    func followupProject(id: UUID, locale: String) -> Mission {
        func tr(_ french: String, _ english: String) -> String { locale == "fr" ? french : english }
        switch self {
        case .beginner:
            return Mission(id: id,
                title: tr("Documenter un premier dépannage", "Document a first troubleshooting task"),
                outcome: tr("Résoudre un problème simple en suivant une méthode.", "Resolve a simple issue methodically."),
                context: tr("Sur un appareil de test, vérifier pourquoi un fichier ne s’ouvre pas. Noter le message, le type de fichier et une solution possible.", "On a test device, investigate a file that will not open. Note the message, file type and a possible solution."),
                constraints: tr("Ne modifier aucun fichier important.", "Do not change important files."),
                acceptance: tr("Une fiche explique le problème, les vérifications et le résultat.", "A note explains the problem, checks and result."),
                tests: tr("Reproduire avec un fichier fictif et vérifier que la solution fonctionne.", "Reproduce with a sample file and check the solution."))
        case .student:
            return Mission(id: id,
                title: tr("Préparer un oral technique", "Prepare a technical oral exam"),
                outcome: tr("Expliquer un concept et démontrer sa compréhension.", "Explain a concept and demonstrate understanding."),
                context: tr("Choisir DNS, bases de données ou programmation. Construire une fiche, un schéma et trois questions de révision.", "Choose DNS, databases or programming. Prepare notes, a diagram and three review questions."),
                constraints: tr("Citer une ressource fiable et utiliser un exemple personnel.", "Cite a reliable resource and use your own example."),
                acceptance: tr("Présenter le concept en trois minutes et répondre aux questions.", "Present the concept in three minutes and answer the questions."),
                tests: tr("Répondre sans la fiche, puis corriger les erreurs.", "Answer without notes, then correct mistakes."))
        case .technician:
            return Mission(id: id,
                title: tr("Traiter un ticket de support", "Handle a support ticket"),
                outcome: tr("Qualifier un incident et produire un compte rendu utilisable.", "Classify an incident and produce a useful report."),
                context: tr("Simuler une imprimante indisponible : recueillir les symptômes, définir l’impact, isoler la panne et documenter la résolution.", "Simulate an unavailable printer: collect symptoms, define impact, isolate the fault and document resolution."),
                constraints: tr("Appareil autorisé, aucune donnée personnelle.", "Authorized device, no personal data."),
                acceptance: tr("Le ticket contient priorité, hypothèses, résultat et escalade si nécessaire.", "The ticket includes priority, hypotheses, outcome and escalation if needed."),
                tests: tr("Vérifier la résolution avec une impression de test ou documenter le blocage.", "Verify with a test print or document the blocker."))
        case .developer:
            return Mission(id: id,
                title: tr("Construire une petite API locale", "Build a small local API"),
                outcome: tr("Créer un service de tâches documenté et testable.", "Create a documented, testable task service."),
                context: tr("Définir un modèle de tâche, une route de lecture et une de création. Ajouter une validation et un README.", "Define a task model, read and create routes. Add validation and a README."),
                constraints: tr("Données fictives, environnement local, aucun secret dans le code.", "Fictional data, local environment, no secrets in code."),
                acceptance: tr("Les routes répondent correctement et les erreurs sont explicites.", "Routes respond correctly and errors are explicit."),
                tests: tr("Tester lecture, création valide et entrée invalide.", "Test reading, valid creation and invalid input."))
        case .itPro:
            return Mission(id: id,
                title: tr("Préparer un contrôle de disponibilité", "Prepare an availability check"),
                outcome: tr("Détecter une interruption et définir une procédure de reprise.", "Detect downtime and define a recovery procedure."),
                context: tr("Dans un laboratoire, surveiller un service local, noter son état et écrire une procédure de reprise.", "In a lab, monitor a local service, record its state and write a recovery procedure."),
                constraints: tr("Aucune intervention sur un système de production.", "No changes to production systems."),
                acceptance: tr("Le rapport contient un contrôle, une alerte et une procédure de reprise.", "The report contains a check, alert and recovery procedure."),
                tests: tr("Arrêter puis relancer le service de test et relever les observations.", "Stop and restart the test service, recording observations."))
        case .cyberSwitch:
            return Mission(id: id,
                title: tr("Analyser un incident fictif", "Analyze a fictional incident"),
                outcome: tr("Identifier les signaux suspects et recommander des mesures défensives.", "Identify suspicious signals and recommend defensive measures."),
                context: tr("Inventer un journal de connexions avec des échecs répétés et une connexion inhabituelle. Construire une chronologie et proposer une réponse.", "Invent a login log with repeated failures and an unusual login. Build a timeline and recommend a response."),
                constraints: tr("Analyse sur données fictives, aucune intrusion ni action réelle.", "Analyze fictional data only, no intrusion or real intervention."),
                acceptance: tr("Le rapport sépare faits, hypothèses, impact et recommandations.", "The report separates facts, hypotheses, impact and recommendations."),
                tests: tr("Vérifier que chaque hypothèse s’appuie sur un événement du journal.", "Check that each hypothesis is supported by a log event."))
        }
    }

    // Different onboarding goals and first actions, not just renamed profile buttons.
    struct Experience {
        let headline: String
        let outcome: String
        let action: String
        let practices: [String]
        let asset: String
        let symbol: String
    }

    func experience(_ locale: String) -> Experience {
        let fr = locale == "fr"
        switch self {
        case .beginner:
            return .init(headline: fr ? "Tes premiers pas dans l’informatique" : "Your first steps in IT",
                         outcome: fr ? "Comprends les bases avant de te spécialiser." : "Learn the fundamentals before specializing.",
                         action: fr ? "Commencer les fondamentaux" : "Start the fundamentals",
                         practices: fr ? ["Découvrir le vocabulaire", "Faire une première révision", "Noter ce que tu as appris"] : ["Discover the vocabulary", "Complete a first review", "Record what you learned"],
                         asset: "EditorialHumanLearning", symbol: "leaf")
        case .student:
            return .init(headline: fr ? "Construis ton prochain diplôme" : "Build toward your next qualification",
                         outcome: fr ? "Transforme tes révisions en compétences démontrables." : "Turn revision into demonstrable skills.",
                         action: fr ? "Choisir une certification" : "Choose a certification",
                         practices: fr ? ["Choisir un objectif", "Réviser les domaines associés", "Documenter un projet"] : ["Choose a goal", "Review related domains", "Document a project"],
                         asset: "EditorialLearning", symbol: "graduationcap")
        case .technician:
            return .init(headline: fr ? "Ton poste de diagnostic" : "Your troubleshooting station",
                         outcome: fr ? "Observe, identifie puis documente les incidents." : "Observe, identify and document incidents.",
                         action: fr ? "Superviser mon PC" : "Monitor my PC",
                         practices: fr ? ["Connecter un ordinateur", "Observer CPU, RAM et stockage", "Consigner un incident"] : ["Connect a computer", "Review CPU, RAM and storage", "Record an incident"],
                         asset: "EditorialHumanSupport", symbol: "wrench.and.screwdriver")
        case .developer:
            return .init(headline: fr ? "De l’idée au code" : "From idea to code",
                         outcome: fr ? "Comprends un extrait, structure une mission puis prépare une livraison." : "Understand a snippet, organize a mission and prepare a release.",
                         action: fr ? "Analyser mon code" : "Analyze my code",
                         practices: fr ? ["Comprendre un extrait", "Créer une mission", "Contrôler la livraison"] : ["Understand a snippet", "Create a mission", "Review the release"],
                         asset: "ApprovedKeyboard", symbol: "chevron.left.forwardslash.chevron.right")
        case .itPro:
            return .init(headline: fr ? "Ton centre d’opérations IT" : "Your IT operations center",
                         outcome: fr ? "Priorise tes missions et garde un œil sur ton environnement." : "Prioritize missions and monitor your environment.",
                         action: fr ? "Ouvrir mon espace de travail" : "Open my work area",
                         practices: fr ? ["Prioriser les missions", "Contrôler l’état du PC", "Maintenir les compétences"] : ["Prioritize missions", "Check computer status", "Maintain skills"],
                         asset: "EditorialServer", symbol: "server.rack")
        case .cyberSwitch:
            return .init(headline: fr ? "Cap vers la cybersécurité" : "Your cybersecurity journey",
                         outcome: fr ? "Apprends à comprendre et défendre les systèmes." : "Learn to understand and defend systems.",
                         action: fr ? "Étudier les fondamentaux cyber" : "Study cybersecurity fundamentals",
                         practices: fr ? ["Revoir réseaux et sécurité", "Choisir un objectif de certification", "Lire les alertes vérifiées"] : ["Review networks and security", "Choose a certification goal", "Read verified alerts"],
                         asset: "ApprovedCity", symbol: "shield.lefthalf.filled")
        }
    }

    var icon: String {
        switch self {
        case .beginner: "leaf"
        case .student: "book"
        case .technician: "wrench.and.screwdriver"
        case .developer: "chevron.left.forwardslash.chevron.right"
        case .itPro: "server.rack"
        case .cyberSwitch: "shield.lefthalf.filled"
        }
    }

    func name(_ locale: String) -> String {
        NativeLearnerProfileCopy.row(locale)[NativeLearnerProfileCopy.Key.allCases.count + Self.allCases.firstIndex(of: self)!]
    }
}

enum NativeLearnerProfileCopy {
    enum Key: Int, CaseIterable { case forYou, prompt, privacy, change }

    static func text(_ key: Key, _ locale: String) -> String { row(locale)[key.rawValue] }

    static func row(_ locale: String) -> [String] { rows[locale] ?? rows["fr"]! }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = rows[locale], row.count == Key.allCases.count + NativeLearnerProfile.allCases.count else { return false }
        return row.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    // forYou, prompt, privacy, change, then the six profiles in declaration order.
    private static let rows: [String: [String]] = [
        "fr": ["Pour vous", "Quel profil vous ressemble ?",
               "Facultatif. Il adapte ces suggestions et reste sur cet appareil.", "Changer de profil",
               "Débutant", "Étudiant", "Technicien", "Développeur", "Professionnel IT", "Reconversion cybersécurité"],
        "en": ["For you", "Which profile sounds like you?",
               "Optional. It tailors these suggestions and stays on this device.", "Change profile",
               "Beginner", "Student", "Technician", "Developer", "IT professional", "Moving into cybersecurity"],
        "ar": ["من أجلك", "أي ملف يشبهك؟",
               "اختياري. يكيّف هذه الاقتراحات ويبقى على هذا الجهاز.", "تغيير الملف",
               "مبتدئ", "طالب", "فني", "مطوّر", "محترف تقنية معلومات", "التحول إلى الأمن السيبراني"],
        "de": ["Für dich", "Welches Profil passt zu dir?",
               "Optional. Es passt diese Vorschläge an und bleibt auf diesem Gerät.", "Profil ändern",
               "Einsteiger", "Studierende", "Techniker", "Entwickler", "IT-Profi", "Quereinstieg Cybersicherheit"],
        "es": ["Para ti", "¿Qué perfil se parece a ti?",
               "Opcional. Adapta estas sugerencias y se queda en este dispositivo.", "Cambiar de perfil",
               "Principiante", "Estudiante", "Técnico", "Desarrollador", "Profesional de TI", "Reconversión a ciberseguridad"],
        "hi": ["आपके लिए", "कौन-सी प्रोफ़ाइल आप जैसी है?",
               "वैकल्पिक। यह इन सुझावों को आपके अनुसार ढालती है और इसी डिवाइस पर रहती है।", "प्रोफ़ाइल बदलें",
               "शुरुआती", "छात्र", "तकनीशियन", "डेवलपर", "आईटी पेशेवर", "साइबर सुरक्षा में करियर बदलाव"],
        "id": ["Untuk Anda", "Profil mana yang paling sesuai dengan Anda?",
               "Opsional. Profil ini menyesuaikan saran dan tetap di perangkat ini.", "Ganti profil",
               "Pemula", "Pelajar", "Teknisi", "Pengembang", "Profesional TI", "Beralih ke keamanan siber"],
        "it": ["Per te", "Quale profilo ti somiglia?",
               "Facoltativo. Adatta questi suggerimenti e resta su questo dispositivo.", "Cambia profilo",
               "Principiante", "Studente", "Tecnico", "Sviluppatore", "Professionista IT", "Riconversione alla cybersicurezza"],
        "ja": ["あなたへのおすすめ", "あなたに近いプロフィールは？",
               "任意です。おすすめを調整し、このデバイスにのみ保存されます。", "プロフィールを変更",
               "初心者", "学生", "技術者", "開発者", "IT プロフェッショナル", "サイバーセキュリティへの転職"],
        "ko": ["맞춤 추천", "어떤 프로필이 나와 비슷한가요?",
               "선택 사항입니다. 추천을 맞춤화하며 이 기기에만 저장됩니다.", "프로필 변경",
               "입문자", "학생", "기술자", "개발자", "IT 전문가", "사이버 보안으로 전환"],
        "nl": ["Voor jou", "Welk profiel past bij jou?",
               "Optioneel. Het past deze suggesties aan en blijft op dit apparaat.", "Profiel wijzigen",
               "Beginner", "Student", "Technicus", "Ontwikkelaar", "IT-professional", "Omscholing naar cybersecurity"],
        "pt": ["Para você", "Qual perfil combina com você?",
               "Opcional. Ajusta estas sugestões e fica neste dispositivo.", "Mudar de perfil",
               "Iniciante", "Estudante", "Técnico", "Desenvolvedor", "Profissional de TI", "Transição para cibersegurança"],
        "ru": ["Для вас", "Какой профиль вам ближе?",
               "Необязательно. Профиль настраивает эти подсказки и хранится только на этом устройстве.", "Сменить профиль",
               "Новичок", "Студент", "Техник", "Разработчик", "ИТ-специалист", "Переход в кибербезопасность"],
        "tr": ["Sizin için", "Hangi profil size benziyor?",
               "İsteğe bağlı. Bu önerileri uyarlar ve bu cihazda kalır.", "Profili değiştir",
               "Yeni başlayan", "Öğrenci", "Teknisyen", "Geliştirici", "BT uzmanı", "Siber güvenliğe geçiş"],
        "vi": ["Dành cho bạn", "Hồ sơ nào giống bạn nhất?",
               "Không bắt buộc. Hồ sơ điều chỉnh các gợi ý này và chỉ lưu trên thiết bị này.", "Đổi hồ sơ",
               "Người mới bắt đầu", "Sinh viên", "Kỹ thuật viên", "Lập trình viên", "Chuyên gia CNTT", "Chuyển sang an ninh mạng"],
        "zh-Hans": ["为你推荐", "哪种身份最像你？",
                    "可选。它会调整这些建议，并只保存在本设备上。", "更改身份",
                    "初学者", "学生", "技术员", "开发者", "IT 专业人员", "转行网络安全"]
    ]
}

/// Home panel: asks for a profile once (optional), then shows three suggestions that open
/// existing client screens.
struct NativeForYouPanel: View {
    let language: NativeShellLocale
    let open: (NativeLearnerProfile.Suggestion) -> Void
    let launch: (NativeLearnerProfile) -> Void
    let active: Bool
    let primaryPresentedAbove: Bool
    @State private var greeting: NativeVekMotion.Mood = .welcome
    @Environment(\.dynamicTypeSize) private var type

    @AppStorage private var stored: String
    @State private var choosing = false

    init(language: NativeShellLocale, open: @escaping (NativeLearnerProfile.Suggestion) -> Void, launch: @escaping (NativeLearnerProfile) -> Void, active: Bool = true, primaryPresentedAbove: Bool = false) {
        self.language = language
        self.open = open
        self.launch = launch
        self.active = active
        self.primaryPresentedAbove = primaryPresentedAbove
        _stored = AppStorage(wrappedValue: "", NativeAccounts.storageKey(NativeLearnerProfile.storageKey))
    }

    private func t(_ key: NativeLearnerProfileCopy.Key) -> String { NativeLearnerProfileCopy.text(key, language.identifier) }

    private func choice(_ profile: NativeLearnerProfile) -> some View {
        Button {
            greeting = .encouragement
            stored = profile.rawValue
            choosing = false
        } label: {
            Label(profile.name(language.identifier), systemImage: profile.icon)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, 10)
                .background(VEKAIDTheme.ink.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("native-for-you-choose-\(profile.rawValue)")
    }

    private func introduction(_ title: String, _ detail: String, id: String) -> some View {
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(id)
                Text(detail).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }.frame(maxWidth: .infinity, alignment: .leading)
            NativeVekCompanion(mood: greeting, size: type.isAccessibilitySize ? 96 : 116, active: active, repeats: true)
        }
    }

    var body: some View {
        VEKAIDPanel(.raised) {
            VStack(alignment: .leading, spacing: 12) {
                if let profile = NativeLearnerProfile.stored(stored), !choosing {
                    Text(t(.forYou) + " · " + profile.name(language.identifier))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("native-for-you-title")
                    let plan = profile.experience(language.identifier)
                    introduction(plan.headline, plan.outcome, id: "native-vek-welcome")
                    if !primaryPresentedAbove {
                        Button { launch(profile) } label: {
                            NativeProductRoute(title: plan.action, icon: plan.symbol)
                        }
                        .buttonStyle(NativeEditorialPressStyle())
                        .accessibilityIdentifier("native-profile-primary-\(profile.rawValue)")
                    }
                    VStack(alignment: .leading, spacing: 9) {
                        ForEach(Array(plan.practices.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("\(index + 1)").font(.caption.monospacedDigit().weight(.bold))
                                    .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                    .frame(width: 24)
                                Text(step).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    ForEach(profile.suggestions, id: \.self) { suggestion in
                        Button { open(suggestion) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: suggestion.icon).foregroundStyle(VEKAIDTheme.muted)
                                    .frame(width: 22).accessibilityHidden(true)
                                Text(suggestion.title(language)).multilineTextAlignment(.leading)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                                    .foregroundStyle(VEKAIDTheme.muted).accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native-for-you-open-\(suggestion.rawValue)")
                    }
                    Button(t(.change)) { greeting = .attention; choosing = true }
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("native-for-you-change")
                } else {
                    introduction(t(.prompt), t(.privacy), id: "native-for-you-prompt")
                    // Not lazy: the six choices always exist for VoiceOver and UI tests, even when the
                    // panel is partly below the fold (a LazyVGrid did not create them off screen).
                    if type.isAccessibilitySize {
                        VStack(spacing: 8) { ForEach(NativeLearnerProfile.allCases) { choice($0) } }
                    } else {
                    Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
                        ForEach(Array(stride(from: 0, to: NativeLearnerProfile.allCases.count, by: 2)), id: \.self) { start in
                            GridRow {
                                ForEach(Array(NativeLearnerProfile.allCases[start..<min(start + 2, NativeLearnerProfile.allCases.count)])) { profile in
                                    choice(profile)
                                }
                            }
                        }
                    }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
