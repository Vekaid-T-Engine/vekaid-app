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

/// The practice browser and read-only dictionary share the Academy locale, including in RTL.
enum AcademyBrowserCopy {
    enum Key: Int, CaseIterable {
        case topics, quiz, order, size, choose, start, studied, correct, dictionary, readOnly, reveal
    }

    private static let rows = [
        "fr": ["Domaines IT", "Quiz mixte", "Les fiches inédites passent avant les révisions dues, puis les plus anciennes.", "Nombre de questions", "Choisir les domaines", "Commencer le quiz", "Étudiées", "Correctes à la dernière réponse", "Dictionnaire IT", "Lis une explication et essaie l’exercice sans modifier ta progression.", "Afficher la réponse"],
        "en": ["IT topics", "Mixed quiz", "Unseen cards come first, followed by due reviews and then older reviews.", "Question count", "Choose topics", "Start mixed quiz", "Studied", "Correct on last answer", "IT knowledge library", "Read an explanation and try the exercise without changing your progress.", "Show answer"],
        "es": ["Temas de informática", "Cuestionario mixto", "Primero verás las fichas nuevas, después los repasos pendientes y luego los más antiguos.", "Número de preguntas", "Elegir temas", "Empezar el cuestionario", "Estudiadas", "Última respuesta correcta", "Diccionario de informática", "Lee la explicación y prueba el ejercicio sin cambiar tu progreso.", "Mostrar respuesta"],
        "de": ["IT-Themen", "Gemischtes Quiz", "Neue Karten kommen zuerst, dann fällige und anschließend ältere Wiederholungen.", "Anzahl der Fragen", "Themen auswählen", "Quiz starten", "Gelernt", "Zuletzt richtig beantwortet", "IT-Wörterbuch", "Lies die Erklärung und probiere die Übung aus. Dein Lernstand bleibt unverändert.", "Antwort anzeigen"],
        "it": ["Argomenti IT", "Quiz misto", "Prima le schede nuove, poi i ripassi in scadenza e infine quelli più vecchi.", "Numero di domande", "Scegli argomenti", "Inizia il quiz", "Studiate", "Ultima risposta corretta", "Dizionario IT", "Leggi la spiegazione e prova l’esercizio senza modificare i tuoi progressi.", "Mostra la risposta"],
        "pt": ["Temas de TI", "Quiz misto", "Os cartões novos vêm primeiro, seguidos das revisões pendentes e das mais antigas.", "Número de perguntas", "Escolher temas", "Iniciar quiz", "Estudados", "Última resposta correta", "Dicionário de TI", "Leia a explicação e faça o exercício sem alterar o seu progresso.", "Mostrar resposta"],
        "nl": ["IT-onderwerpen", "Gemengde quiz", "Eerst komen nieuwe kaarten, dan geplande herhalingen en daarna oudere herhalingen.", "Aantal vragen", "Onderwerpen kiezen", "Quiz starten", "Bestudeerd", "Laatste antwoord juist", "IT-woordenboek", "Lees de uitleg en probeer de oefening zonder je voortgang te wijzigen.", "Antwoord tonen"],
        "ru": ["Темы ИТ", "Смешанный тест", "Сначала новые карточки, затем запланированные повторения и после них более старые.", "Количество вопросов", "Выбрать темы", "Начать тест", "Изучено", "Последний ответ верный", "Словарь ИТ", "Прочитайте объяснение и выполните упражнение. Ваш прогресс не изменится.", "Показать ответ"],
        "tr": ["BT konuları", "Karma test", "Önce yeni kartlar, ardından zamanı gelen tekrarlar ve daha eski tekrarlar gösterilir.", "Soru sayısı", "Konuları seç", "Testi başlat", "Çalışılan", "Son yanıt doğru", "BT sözlüğü", "İlerlemeni değiştirmeden açıklamayı oku ve alıştırmayı dene.", "Yanıtı göster"],
        "ar": ["مواضيع تقنية المعلومات", "اختبار متنوع", "تظهر البطاقات الجديدة أولًا، ثم المراجعات المستحقة، ثم المراجعات الأقدم.", "عدد الأسئلة", "اختيار المواضيع", "بدء الاختبار", "تمت دراستها", "الإجابة الأخيرة صحيحة", "قاموس تقنية المعلومات", "اقرأ الشرح وجرّب التمرين دون تغيير تقدّمك.", "عرض الإجابة"],
        "hi": ["आईटी विषय", "मिश्रित प्रश्नोत्तरी", "पहले नए कार्ड, फिर नियत समीक्षाएँ और उसके बाद पुरानी समीक्षाएँ आती हैं।", "प्रश्नों की संख्या", "विषय चुनें", "प्रश्नोत्तरी शुरू करें", "पढ़े गए", "पिछला उत्तर सही", "आईटी शब्दकोश", "अपनी प्रगति बदले बिना विवरण पढ़ें और अभ्यास करें।", "उत्तर दिखाएँ"],
        "ja": ["IT 分野", "総合クイズ", "新しいカード、復習時期が来たカード、以前に復習したカードの順に出題します。", "問題数", "分野を選ぶ", "クイズを始める", "学習済み", "前回正解", "IT 用語辞典", "進捗を変えずに解説を読んで練習できます。", "答えを表示"],
        "ko": ["IT 분야", "종합 퀴즈", "새 카드, 복습할 때가 된 카드, 이전에 복습한 카드 순서로 나옵니다.", "문제 수", "분야 선택", "퀴즈 시작", "학습 완료", "마지막 답변 정답", "IT 용어 사전", "진행 상황을 바꾸지 않고 설명을 읽고 연습해 보세요.", "정답 보기"],
        "zh-Hans": ["IT 主题", "综合测验", "先学习新卡片，再复习到期的卡片，最后回顾较早学过的卡片。", "题目数量", "选择主题", "开始测验", "已学习", "上次回答正确", "IT 词典", "阅读说明并尝试练习，不会改变学习进度。", "显示答案"],
        "vi": ["Chủ đề CNTT", "Trắc nghiệm tổng hợp", "Thẻ mới xuất hiện trước, tiếp theo là các thẻ đến hạn ôn tập rồi đến các thẻ đã ôn từ lâu.", "Số câu hỏi", "Chọn chủ đề", "Bắt đầu", "Đã học", "Lần trả lời gần nhất đúng", "Từ điển CNTT", "Đọc giải thích và thử làm bài tập mà không thay đổi tiến độ.", "Xem đáp án"],
        "id": ["Topik TI", "Kuis campuran", "Kartu baru muncul lebih dulu, lalu ulasan yang jatuh tempo dan ulasan yang lebih lama.", "Jumlah pertanyaan", "Pilih topik", "Mulai kuis", "Dipelajari", "Jawaban terakhir benar", "Kamus TI", "Baca penjelasan dan coba latihannya tanpa mengubah kemajuanmu.", "Tampilkan jawaban"]
    ]

    static func complete(_ locale: String) -> Bool {
        guard let row = rows[locale], row.count == Key.allCases.count else { return false }
        return row.allSatisfy { !$0.isEmpty }
    }

    static func text(_ key: Key, locale: String) -> String {
        (rows[locale] ?? rows["en"]!)[key.rawValue]
    }
}
