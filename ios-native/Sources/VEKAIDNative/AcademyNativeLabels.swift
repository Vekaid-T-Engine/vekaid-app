import Foundation

/// Native translations for the Academy labels that the pinned web data leaves in French in every
/// other language (listed by the generator in `fallbackUI`). The generated packs stay byte-exact;
/// these apply only where a pack still returns the French key. Added 8 December 2026 after the
/// 16-language audit of the refinement lots.
enum AcademyNativeLabels {
    static let keys = [
        "Effacer", "Aucun résultat", "Réessayer", "Source", "Référence officielle", "Type de formation",
        "Traduction automatique", "Certaines fiches restent en français.",
        "Correct. Prochaine révision dans {n} jour(s).", "Impossible de charger les données.",
        "Questions originales non officielles."
    ]

    // Same order as `keys`.
    private static let rows: [String: [String]] = [
        "en": ["Clear", "No results", "Try again", "Source", "Official reference", "Training type",
               "Machine translation", "Some cards are still in French.", "Correct. Next review in {n} day(s).",
               "Unable to load data.", "Original, unofficial questions."],
        "de": ["Löschen", "Keine Ergebnisse", "Erneut versuchen", "Quelle", "Offizielle Referenz", "Art der Schulung",
               "Maschinelle Übersetzung", "Einige Karten sind noch auf Französisch.",
               "Richtig. Nächste Wiederholung in {n} Tag(en).", "Daten konnten nicht geladen werden.",
               "Eigene, inoffizielle Fragen."],
        "es": ["Borrar", "Sin resultados", "Reintentar", "Fuente", "Referencia oficial", "Tipo de formación",
               "Traducción automática", "Algunas fichas siguen en francés.", "Correcto. Próximo repaso en {n} día(s).",
               "No se pudieron cargar los datos.", "Preguntas originales no oficiales."],
        "it": ["Cancella", "Nessun risultato", "Riprova", "Fonte", "Riferimento ufficiale", "Tipo di formazione",
               "Traduzione automatica", "Alcune schede sono ancora in francese.",
               "Corretto. Prossimo ripasso tra {n} giorno/i.", "Impossibile caricare i dati.",
               "Domande originali non ufficiali."],
        "pt": ["Limpar", "Nenhum resultado", "Tentar novamente", "Fonte", "Referência oficial", "Tipo de formação",
               "Tradução automática", "Algumas fichas ainda estão em francês.", "Correto. Próxima revisão em {n} dia(s).",
               "Não foi possível carregar os dados.", "Perguntas originais não oficiais."],
        "nl": ["Wissen", "Geen resultaten", "Opnieuw proberen", "Bron", "Officiële referentie", "Type opleiding",
               "Machinevertaling", "Sommige kaarten zijn nog in het Frans.", "Juist. Volgende herhaling over {n} dag(en).",
               "Gegevens konden niet worden geladen.", "Eigen, niet-officiële vragen."],
        "ru": ["Очистить", "Нет результатов", "Повторить", "Источник", "Официальный источник", "Тип обучения",
               "Машинный перевод", "Некоторые карточки пока на французском.",
               "Верно. Следующее повторение через {n} дн.", "Не удалось загрузить данные.",
               "Авторские неофициальные вопросы."],
        "tr": ["Temizle", "Sonuç yok", "Tekrar dene", "Kaynak", "Resmî kaynak", "Eğitim türü",
               "Makine çevirisi", "Bazı kartlar hâlâ Fransızca.", "Doğru. Sonraki tekrar {n} gün sonra.",
               "Veriler yüklenemedi.", "Özgün, resmî olmayan sorular."],
        "ar": ["مسح", "لا توجد نتائج", "إعادة المحاولة", "المصدر", "المرجع الرسمي", "نوع التدريب",
               "ترجمة آلية", "بعض البطاقات لا تزال بالفرنسية.", "صحيح. المراجعة التالية بعد {n} يوم.",
               "تعذّر تحميل البيانات.", "أسئلة أصلية غير رسمية."],
        "hi": ["साफ़ करें", "कोई परिणाम नहीं", "फिर से कोशिश करें", "स्रोत", "आधिकारिक संदर्भ", "प्रशिक्षण का प्रकार",
               "मशीनी अनुवाद", "कुछ कार्ड अभी भी फ़्रेंच में हैं।", "सही। अगला पुनरावलोकन {n} दिन में।",
               "डेटा लोड नहीं हो सका।", "मूल, अनौपचारिक प्रश्न।"],
        "ja": ["消去", "結果がありません", "再試行", "出典", "公式リファレンス", "研修の種類",
               "機械翻訳", "一部のカードはまだフランス語です。", "正解。次の復習は{n}日後です。",
               "データを読み込めません。", "独自の非公式問題です。"],
        "ko": ["지우기", "결과 없음", "다시 시도", "출처", "공식 참고 자료", "교육 유형",
               "기계 번역", "일부 카드는 아직 프랑스어입니다.", "정답입니다. 다음 복습은 {n}일 후입니다.",
               "데이터를 불러올 수 없습니다.", "자체 제작한 비공식 문제입니다."],
        "zh-Hans": ["清除", "无结果", "重试", "来源", "官方参考", "培训类型",
                    "机器翻译", "部分卡片仍为法语。", "正确。下次复习在 {n} 天后。",
                    "无法加载数据。", "原创的非官方题目。"],
        "vi": ["Xóa", "Không có kết quả", "Thử lại", "Nguồn", "Tài liệu tham khảo chính thức", "Loại hình đào tạo",
               "Bản dịch máy", "Một số thẻ vẫn bằng tiếng Pháp.", "Chính xác. Lần ôn tiếp theo sau {n} ngày.",
               "Không thể tải dữ liệu.", "Câu hỏi tự soạn, không chính thức."],
        "id": ["Hapus", "Tidak ada hasil", "Coba lagi", "Sumber", "Referensi resmi", "Jenis pelatihan",
               "Terjemahan mesin", "Beberapa kartu masih dalam bahasa Prancis.", "Benar. Ulasan berikutnya dalam {n} hari.",
               "Tidak dapat memuat data.", "Soal orisinal, tidak resmi."]
    ]

    static var locales: Set<String> { Set(rows.keys) }

    static func text(_ key: String, locale: String) -> String? {
        guard let row = rows[locale], let i = keys.firstIndex(of: key), i < row.count else { return nil }
        return row[i]
    }
}
