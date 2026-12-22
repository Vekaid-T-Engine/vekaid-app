import Foundation

enum NativePublicPlaybookCopy {
    enum Field: Int, CaseIterable { case provenance, disclosure, chapters, search, unavailable }

    static var supported: Set<String> { Set(rows.keys) }

    static func text(_ field: Field, _ code: String) -> String {
        let values = (rows[code] ?? english).split(separator: "|", omittingEmptySubsequences: false)
        return String(values[field.rawValue])
    }

    private static let english = "Source|Public summary in the original French. Private documents are not included.|Chapters|Search chapters|The public summary is unavailable."
    private static let rows = [
        "en": english,
        "fr": "Provenance|Synthèse publique en français original. Les documents privés ne sont pas inclus.|Chapitres|Rechercher dans les chapitres|La synthèse publique n’a pas pu être ouverte.",
        "ar": "المصدر|ملخص عام باللغة الفرنسية الأصلية. لا يتضمن المستندات الخاصة.|الفصول|ابحث في الفصول|الملخص العام غير متاح.",
        "de": "Quelle|Öffentliche Zusammenfassung im französischen Original. Private Dokumente sind nicht enthalten.|Kapitel|Kapitel durchsuchen|Die öffentliche Zusammenfassung ist nicht verfügbar.",
        "es": "Fuente|Resumen público en francés original. No incluye documentos privados.|Capítulos|Buscar en los capítulos|El resumen público no está disponible.",
        "hi": "स्रोत|मूल फ़्रेंच में सार्वजनिक सारांश। निजी दस्तावेज़ शामिल नहीं हैं।|अध्याय|अध्यायों में खोजें|सार्वजनिक सारांश उपलब्ध नहीं है।",
        "id": "Sumber|Ringkasan publik dalam bahasa Prancis asli. Dokumen privat tidak disertakan.|Bab|Cari dalam bab|Ringkasan publik tidak tersedia.",
        "it": "Fonte|Sintesi pubblica in francese originale. I documenti privati non sono inclusi.|Capitoli|Cerca nei capitoli|La sintesi pubblica non è disponibile.",
        "ja": "出典|フランス語原文の公開要約です。非公開の文書は含まれていません。|章|章を検索|公開要約を利用できません。",
        "ko": "출처|프랑스어 원문 공개 요약입니다. 비공개 문서는 포함되지 않습니다.|장|장 검색|공개 요약을 사용할 수 없습니다.",
        "nl": "Bron|Openbare samenvatting in het oorspronkelijke Frans. Privédocumenten zijn niet opgenomen.|Hoofdstukken|Zoeken in hoofdstukken|De openbare samenvatting is niet beschikbaar.",
        "pt": "Fonte|Resumo público em francês original. Não inclui documentos privados.|Capítulos|Pesquisar nos capítulos|O resumo público não está disponível.",
        "ru": "Источник|Общедоступное резюме на языке оригинала — французском. Закрытые документы не включены.|Главы|Поиск по главам|Общедоступное резюме недоступно.",
        "tr": "Kaynak|Özgün Fransızca dilinde herkese açık özet. Özel belgeler dahil değildir.|Bölümler|Bölümlerde ara|Herkese açık özet kullanılamıyor.",
        "vi": "Nguồn|Bản tóm tắt công khai bằng tiếng Pháp gốc. Không bao gồm tài liệu riêng tư.|Chương|Tìm trong các chương|Bản tóm tắt công khai không khả dụng.",
        "zh-Hans": "来源|公开摘要保留法语原文，不包含非公开文件。|章节|搜索章节|无法打开公开摘要。"
    ]
}
