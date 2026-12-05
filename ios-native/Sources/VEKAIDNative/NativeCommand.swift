import Foundation

/// A route from the command palette to a real native screen. This index contains
/// neither commands that mutate data nor any private content.
enum NativeCommand: String, CaseIterable, Identifiable {
    case today, missions, briefing, academy, certifications, live, security, guardian, ecosystem, github, workspace, secondBrain, playbook, profile
    case projects, agents, evidence, studio, release
    var id: String { rawValue }

    func title(_ language: NativeShellLocale) -> String {
        switch self {
        case .today: language.text(.today)
        case .missions: language.text(.missions)
        case .briefing: language.text(.dailyBriefing)
        case .academy: language.text(.academy)
        case .certifications: Self.certificationTitles[language.identifier] ?? "Certification Center"
        case .security: NativeSecurityEvidenceCopy.text(.title, language.identifier)
        case .live: language.text(.openIntel)
        case .guardian: "VEKAID Guardian"
        case .ecosystem: language.text(.projectsAndAgents)
        case .github: "GitHub"
        case .workspace: language.text(.workspaceMigration)
        case .secondBrain: "Second Brain"
        case .playbook: NativeEcosystemCopy.text(.playbook, language.identifier)
        case .profile: language.text(.you)
        case .projects, .agents, .evidence, .studio, .release:
            editorialCopy(language)
        }
    }

    var symbol: String {
        switch self {
        case .today: "house"
        case .missions: "briefcase"
        case .briefing: "newspaper"
        case .academy: "graduationcap"
        case .certifications: "checkmark.seal"
        case .security: "shield"
        case .live: "antenna.radiowaves.left.and.right"
        case .guardian: "checkmark.shield"
        case .ecosystem: "square.grid.2x2"
        case .github: "point.3.connected.trianglepath.dotted"
        case .workspace: "tray.full"
        case .secondBrain: "note.text"
        case .playbook: "book.closed"
        case .profile: "person.crop.circle"
        case .projects: "square.grid.2x2"
        case .agents: "person.3"
        case .evidence: "checkmark.seal"
        case .studio: "film"
        case .release: "checklist"
        }
    }

    private var aliases: String {
        switch self {
        case .today: "home accueil dashboard mission control"
        case .missions: "work task ticket travail tâches"
        case .briefing: "intel news cyber veille actualités mondiales"
        case .academy: "learn cours bibliothèque"
        case .certifications: "certification certifications examens exams parcours certifications"
        case .security: "sécurité security audit"
        case .live: "live intelligence windows diagnostic appairage"
        case .guardian: "maintenance diagnostics sécurité security audit"
        case .ecosystem: "projects agents projets roles rôles"
        case .github: "snapshot instantané dépôt repository"
        case .workspace: "espace de travail sauvegarde import export données"
        case .secondBrain: "second brain notes mémos fiches"
        case .playbook: "engineering playbook guide prompt master workflow documentation"
        case .profile: "you settings paramètres réglages"
        case .projects: "project portfolio"
        case .agents: "agents directory registre"
        case .evidence: "skills preuves competence evidence"
        case .studio: "studio image media video audio"
        case .release: "release discover publication checklist livraison"
        }
    }

    private static let certificationTitles = [
        "fr": "Centre de certification", "en": "Certification Center", "ar": "مركز الشهادات",
        "de": "Zertifizierungszentrum", "es": "Centro de certificación", "hi": "प्रमाणन केंद्र",
        "id": "Pusat Sertifikasi", "it": "Centro di certificazione", "ja": "認定センター",
        "ko": "인증센터", "nl": "Certificeringscentrum", "pt": "Centro de Certificação",
        "ru": "Центр сертификации", "tr": "Sertifika Merkezi", "vi": "Trung tâm chứng chỉ",
        "zh-Hans": "认证中心",
    ]

    private func editorialCopy(_ language: NativeShellLocale) -> String {
        let row: (projects: String, agents: String, evidence: String, studio: String, release: String)
        switch language.identifier {
        case "en": row = ("Projects", "Agents", "Skills and evidence", "Media Studio", "Release & Discover")
        case "ar": row = ("المشاريع", "الوكلاء", "المهارات والأدلة", "استوديو الوسائط", "الإصدار والاكتشاف")
        case "de": row = ("Projekte", "Agenten", "Kompetenzen und Nachweise", "Medienstudio", "Release und Entdeckung")
        case "es": row = ("Proyectos", "Agentes", "Competencias y evidencias", "Estudio multimedia", "Publicación y descubrimiento")
        case "hi": row = ("परियोजनाएँ", "एजेंट", "कौशल और प्रमाण", "मीडिया स्टूडियो", "रिलीज़ और खोज")
        case "id": row = ("Proyek", "Agen", "Keterampilan dan bukti", "Studio media", "Rilis dan penemuan")
        case "it": row = ("Progetti", "Agenti", "Competenze e prove", "Studio multimediale", "Pubblicazione e scoperta")
        case "ja": row = ("プロジェクト", "エージェント", "スキルと実績", "メディアスタジオ", "リリースと発見")
        case "ko": row = ("프로젝트", "에이전트", "기술과 증빙", "미디어 스튜디오", "릴리스 및 탐색")
        case "nl": row = ("Projecten", "Agenten", "Vaardigheden en bewijs", "Mediastudio", "Uitgave en ontdekking")
        case "pt": row = ("Projetos", "Agentes", "Competências e evidências", "Estúdio de mídia", "Lançamento e descoberta")
        case "ru": row = ("Проекты", "Агенты", "Навыки и подтверждения", "Медиастудия", "Выпуск и поиск")
        case "tr": row = ("Projeler", "Ajanlar", "Beceriler ve kanıtlar", "Medya stüdyosu", "Yayın ve keşif")
        case "vi": row = ("Dự án", "Tác nhân", "Kỹ năng và minh chứng", "Phòng sản xuất đa phương tiện", "Phát hành và khám phá")
        case "zh-Hans": row = ("项目", "智能体", "技能与佐证", "媒体工作室", "发布与发现")
        default: row = ("Projets", "Agents", "Compétences et preuves", "Studio image et média", "Release & Discover")
        }
        switch self {
        case .projects: return row.projects
        case .agents: return row.agents
        case .evidence: return row.evidence
        case .studio: return row.studio
        case .release: return row.release
        default: preconditionFailure("Not an editorial command")
        }
    }

    static func results(_ query: String, language: NativeShellLocale) -> [Self] {
        let french = NativeShellLocale.resolve("fr", systemIdentifier: "fr")
        let english = NativeShellLocale.resolve("en", systemIdentifier: "en")
        let terms = normalize(String(query.prefix(160))).split(whereSeparator: \.isWhitespace)
        let matches = allCases.filter { route in
            let candidate = normalize([route.title(language), route.title(french), route.title(english), route.aliases].joined(separator: " "))
            return terms.allSatisfy { candidate.contains($0) }
        }
        let titleQuery = terms.joined(separator: " ")
        guard !titleQuery.isEmpty else { return matches }
        // Keep stable catalogue ordering within both groups; Return opens the exact localized title first.
        return matches.filter { normalize($0.title(language)) == titleQuery }
             + matches.filter { normalize($0.title(language)) != titleQuery }
    }

    // Drop accents on Latin letters only. Japanese dakuten and Arabic marks have
    // meaning; globally using diacriticInsensitive would also strip those.
    private static func normalize(_ value: String) -> String {
        let latinMarks = #"\p{Latin}\p{M}+"#
        let decomposed = value.decomposedStringWithCompatibilityMapping
        guard let regex = try? NSRegularExpression(pattern: latinMarks) else { return value.lowercased() }
        var result = decomposed
        for match in regex.matches(in: decomposed, range: NSRange(decomposed.startIndex..., in: decomposed)).reversed() {
            if let range = Range(match.range, in: result), let first = result[range].unicodeScalars.first {
                result.replaceSubrange(range, with: String(first))
            }
        }
        return result.precomposedStringWithCanonicalMapping.lowercased()
    }
}

struct NativeCommandCopy {
    let title: String
    let empty: String
    let close: String
    init(_ language: NativeShellLocale) {
        let row: (String, String, String)
        switch language.identifier {
        case "en": row = ("Search VEKAID", "No matching destination", "Close")
        case "ar": row = ("البحث في VEKAID", "لا توجد وجهة مطابقة", "إغلاق")
        case "de": row = ("VEKAID durchsuchen", "Kein passendes Ziel", "Schließen")
        case "es": row = ("Buscar en VEKAID", "No hay destinos que coincidan", "Cerrar")
        case "hi": row = ("VEKAID में खोजें", "कोई मिलती-जुलती स्क्रीन नहीं मिली", "बंद करें")
        case "id": row = ("Cari di VEKAID", "Tidak ada tujuan yang cocok", "Tutup")
        case "it": row = ("Cerca in VEKAID", "Nessuna destinazione corrispondente", "Chiudi")
        case "ja": row = ("VEKAIDを検索", "該当する画面はありません", "閉じる")
        case "ko": row = ("VEKAID 검색", "일치하는 화면이 없습니다", "닫기")
        case "nl": row = ("Zoeken in VEKAID", "Geen passende bestemming", "Sluiten")
        case "pt": row = ("Pesquisar no VEKAID", "Nenhum destino correspondente", "Fechar")
        case "ru": row = ("Поиск в VEKAID", "Подходящих разделов нет", "Закрыть")
        case "tr": row = ("VEKAID'de ara", "Eşleşen hedef yok", "Kapat")
        case "vi": row = ("Tìm trong VEKAID", "Không tìm thấy mục phù hợp", "Đóng")
        case "zh-Hans": row = ("搜索 VEKAID", "没有匹配的页面", "关闭")
        default: row = ("Rechercher dans VEKAID", "Aucune destination trouvée", "Fermer")
        }
        (title, empty, close) = row
    }
}
