import Foundation

/// Counts locally observed source families, never connected services or executed agents.
struct NativeHomeCoverage: Equatable, Sendable {
    enum Source: Equatable, Sendable { case missing, present, unreadable }

    let windows: Source
    let availability: Source
    let github: Source

    init(windows: Source, availability: Source, github: Source) {
        self.windows = windows
        self.availability = availability
        self.github = github
    }

    var observed: Int { [windows, availability, github].filter { $0 == .present }.count }
    var incomplete: Bool { [windows, availability, github].contains(.unreadable) }

    static func local<T>(_ read: () throws -> T?, reportsObservation: (T) -> Bool = { _ in true }) -> Source {
        do {
            guard let record = try read(), reportsObservation(record) else { return .missing }
            return .present
        } catch { return .unreadable }
    }

    enum Copy: Int, CaseIterable { case title, tally, scope, incomplete, check }

    static func text(_ key: Copy, _ code: String) -> String {
        (labels[code] ?? labels["en"]!)[key.rawValue]
    }

    static func hasCopy(_ code: String) -> Bool {
        guard let row = labels[code] else { return false }
        return row.count == Copy.allCases.count && row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": ["Sources observées", "Familles de sources locales présentes", "Rapports PC, instantané GitHub et disponibilité déclarée. Cela n’atteste aucune activité en direct.", "Certaines sources locales n’ont pas pu être vérifiées.", "Ouvrir les vérifications"],
        "en": ["Observed sources", "Local source families present", "PC reports, GitHub snapshots and reported availability. This does not verify live activity.", "Some local sources could not be checked.", "Open checks"],
        "ar": ["المصادر المرصودة", "فئات المصادر المحلية الموجودة", "تقارير الحاسوب ولقطات GitHub والتوافر المبلّغ عنه. لا يثبت ذلك نشاطًا مباشرًا.", "تعذّر التحقق من بعض المصادر المحلية.", "فتح التحققات"],
        "de": ["Beobachtete Quellen", "Vorhandene lokale Quellgruppen", "PC-Berichte, GitHub-Schnappschüsse und gemeldete Verfügbarkeit. Das belegt keine Live-Aktivität.", "Einige lokale Quellen konnten nicht geprüft werden.", "Prüfungen öffnen"],
        "es": ["Fuentes observadas", "Tipos de fuentes locales presentes", "Informes del PC, instantáneas de GitHub y disponibilidad declarada. Esto no demuestra actividad en directo.", "No se pudieron comprobar algunas fuentes locales.", "Abrir las comprobaciones"],
        "hi": ["देखे गए स्रोत", "मौजूद स्थानीय स्रोतों के प्रकार", "पीसी रिपोर्ट, GitHub स्नैपशॉट और बताई गई उपलब्धता। इनसे लाइव गतिविधि की पुष्टि नहीं होती।", "कुछ स्थानीय स्रोतों की जाँच नहीं हो सकी।", "जाँचें खोलें"],
        "id": ["Sumber yang diamati", "Kelompok sumber lokal yang tersedia", "Laporan PC, rekaman GitHub, dan ketersediaan yang dilaporkan. Ini tidak membuktikan aktivitas langsung.", "Beberapa sumber lokal tidak dapat diperiksa.", "Buka pemeriksaan"],
        "it": ["Fonti osservate", "Categorie di fonti locali presenti", "Report del PC, istantanee GitHub e disponibilità dichiarata. Non attestano attività in tempo reale.", "Non è stato possibile verificare alcune fonti locali.", "Apri le verifiche"],
        "ja": ["確認した情報源", "端末内にある情報源の種類", "PC レポート、GitHub スナップショット、報告された利用可否です。リアルタイムの稼働は証明しません。", "一部の端末内の情報源を確認できませんでした。", "確認画面を開く"],
        "ko": ["관측된 출처", "기기에 있는 출처 종류", "PC 보고서, GitHub 스냅샷, 신고된 사용 가능 상태입니다. 실시간 활동을 확인한 것은 아닙니다.", "일부 로컬 출처를 확인하지 못했습니다.", "확인 열기"],
        "nl": ["Waargenomen bronnen", "Aanwezige lokale broncategorieën", "Pc-rapporten, GitHub-momentopnamen en gemelde beschikbaarheid. Dit bewijst geen liveactiviteit.", "Sommige lokale bronnen konden niet worden gecontroleerd.", "Controles openen"],
        "pt": ["Fontes observadas", "Categorias de fontes locais presentes", "Relatórios do PC, registos do GitHub e disponibilidade comunicada. Isto não confirma atividade em tempo real.", "Não foi possível verificar algumas fontes locais.", "Abrir verificações"],
        "ru": ["Наблюдаемые источники", "Виды доступных локальных источников", "Отчёты ПК, снимки GitHub и заявленная доступность. Это не подтверждает текущую активность.", "Некоторые локальные источники не удалось проверить.", "Открыть проверки"],
        "tr": ["Gözlemlenen kaynaklar", "Mevcut yerel kaynak türleri", "Bilgisayar raporları, GitHub anlık görüntüleri ve bildirilen kullanılabilirlik. Bunlar canlı etkinliği doğrulamaz.", "Bazı yerel kaynaklar kontrol edilemedi.", "Kontrolleri aç"],
        "vi": ["Nguồn đã quan sát", "Nhóm nguồn cục bộ hiện có", "Báo cáo máy tính, bản chụp GitHub và trạng thái khả dụng được báo cáo. Không dùng để xác nhận hoạt động trực tiếp.", "Không thể kiểm tra một số nguồn cục bộ.", "Mở phần kiểm tra"],
        "zh-Hans": ["已观察的来源", "本机已有的来源类别", "包括电脑报告、GitHub 快照和手动报告的可用性，不能证明实时活动。", "部分本机来源无法检查。", "打开检查"],
    ]
}
