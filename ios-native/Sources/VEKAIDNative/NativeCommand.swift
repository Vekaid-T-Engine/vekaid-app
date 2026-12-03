import Foundation

/// A route from the command palette to a real native screen. This index contains
/// neither commands that mutate data nor any private content.
enum NativeCommand: String, CaseIterable, Identifiable {
    case today, missions, briefing, academy, live, guardian, ecosystem, github, workspace, playbook, profile
    var id: String { rawValue }

    func title(_ language: NativeShellLocale) -> String {
        switch self {
        case .today: language.text(.today)
        case .missions: language.text(.missions)
        case .briefing: language.text(.dailyBriefing)
        case .academy: language.text(.academy)
        case .live: language.text(.openIntel)
        case .guardian: "VEKAID Guardian"
        case .ecosystem: language.text(.projectsAndAgents)
        case .github: "GitHub"
        case .workspace: language.text(.workspaceMigration)
        case .playbook: "Engineering Playbook"
        case .profile: language.text(.you)
        }
    }

    var symbol: String {
        switch self {
        case .today: "house"
        case .missions: "briefcase"
        case .briefing: "newspaper"
        case .academy: "graduationcap"
        case .live: "antenna.radiowaves.left.and.right"
        case .guardian: "checkmark.shield"
        case .ecosystem: "square.grid.2x2"
        case .github: "point.3.connected.trianglepath.dotted"
        case .workspace: "tray.full"
        case .playbook: "book.closed"
        case .profile: "person.crop.circle"
        }
    }

    private var aliases: String {
        switch self {
        case .today: "home accueil dashboard mission control"
        case .missions: "work task ticket travail tâches"
        case .briefing: "intel news cyber veille actualités mondiales"
        case .academy: "learn cours bibliothèque"
        case .live: "live intelligence windows diagnostic appairage"
        case .guardian: "maintenance diagnostics sécurité security audit"
        case .ecosystem: "projects agents projets roles rôles"
        case .github: "snapshot instantané dépôt repository"
        case .workspace: "second brain espace de travail sauvegarde import export données"
        case .playbook: "guide prompt master workflow documentation"
        case .profile: "you settings paramètres réglages"
        }
    }

    static func results(_ query: String, language: NativeShellLocale) -> [Self] {
        let french = NativeShellLocale.resolve("fr", systemIdentifier: "fr")
        let english = NativeShellLocale.resolve("en", systemIdentifier: "en")
        let terms = normalize(String(query.prefix(160))).split(whereSeparator: \.isWhitespace)
        return allCases.filter { route in
            let candidate = normalize([route.title(language), route.title(french), route.title(english), route.aliases].joined(separator: " "))
            return terms.allSatisfy { candidate.contains($0) }
        }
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
