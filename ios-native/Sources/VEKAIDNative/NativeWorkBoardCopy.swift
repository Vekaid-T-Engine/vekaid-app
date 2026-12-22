enum NativeWorkBoardCopy {
    enum Key: Int, CaseIterable {
        case title, historical, date, area, state, all, open, merged, empty, unavailable, search
    }

    static func text(_ key: Key, _ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    private static let labels: [String: [String]] = [
        "fr": ["Tableau des travaux", "Instantané historique du Web, pas un état GitHub en direct. Les entrées reprennent les intitulés d’origine.", "Date de l’instantané", "Domaine", "État dans l’instantané", "Tous", "Ouverte", "Fusionnée", "Aucune PR correspondante.", "L’instantané est indisponible.", "Rechercher par numéro, titre ou branche"],
        "en": ["Work Board", "Historical web snapshot, not live GitHub status. Entries use their original titles.", "Snapshot date", "Area", "Snapshot status", "All", "Open", "Merged", "No matching pull requests.", "The snapshot is unavailable.", "Search by number, title, or branch"],
        "ar": ["لوحة الأعمال", "لقطة تاريخية من الويب وليست حالة GitHub مباشرة. تُعرض العناوين الأصلية.", "تاريخ اللقطة", "المجال", "الحالة في اللقطة", "الكل", "مفتوح", "مدمج", "لا توجد طلبات سحب مطابقة.", "اللقطة غير متاحة.", "ابحث بالرقم أو العنوان أو الفرع"],
        "de": ["Arbeitsübersicht", "Historischer Web-Schnappschuss, kein Live-Status von GitHub. Die Originaltitel bleiben erhalten.", "Datum des Schnappschusses", "Bereich", "Status im Schnappschuss", "Alle", "Offen", "Zusammengeführt", "Keine passenden Pull Requests.", "Der Schnappschuss ist nicht verfügbar.", "Nach Nummer, Titel oder Branch suchen"],
        "es": ["Tablero de trabajo", "Instantánea histórica de la web, no el estado de GitHub en directo. Se muestran los títulos originales.", "Fecha de la instantánea", "Área", "Estado en la instantánea", "Todos", "Abierta", "Fusionada", "No hay solicitudes de cambios coincidentes.", "La instantánea no está disponible.", "Buscar por número, título o rama"],
        "hi": ["कार्य बोर्ड", "यह वेब का ऐतिहासिक स्नैपशॉट है, GitHub की लाइव स्थिति नहीं। मूल शीर्षक दिखाए गए हैं।", "स्नैपशॉट की तारीख", "क्षेत्र", "स्नैपशॉट में स्थिति", "सभी", "खुला", "मर्ज किया गया", "कोई मेल खाता पुल अनुरोध नहीं।", "स्नैपशॉट उपलब्ध नहीं है।", "नंबर, शीर्षक या शाखा से खोजें"],
        "id": ["Papan kerja", "Cuplikan historis dari web, bukan status langsung GitHub. Judul asli tetap ditampilkan.", "Tanggal cuplikan", "Bidang", "Status pada cuplikan", "Semua", "Terbuka", "Digabungkan", "Tidak ada pull request yang cocok.", "Cuplikan tidak tersedia.", "Cari menurut nomor, judul, atau cabang"],
        "it": ["Bacheca dei lavori", "Istantanea storica del web, non lo stato in tempo reale di GitHub. Le voci mantengono i titoli originali.", "Data dell’istantanea", "Area", "Stato nell’istantanea", "Tutti", "Aperta", "Unita", "Nessuna pull request corrispondente.", "L’istantanea non è disponibile.", "Cerca per numero, titolo o ramo"],
        "ja": ["作業ボード", "ウェブ版の履歴スナップショットです。GitHub の現在の状態ではありません。タイトルは原文のままです。", "スナップショットの日付", "分野", "記録時の状態", "すべて", "オープン", "マージ済み", "該当するプルリクエストはありません。", "スナップショットを利用できません。", "番号、タイトル、ブランチで検索"],
        "ko": ["작업 보드", "웹의 과거 스냅샷이며 GitHub 실시간 상태가 아닙니다. 제목은 원문 그대로 표시됩니다.", "스냅샷 날짜", "분야", "스냅샷 상태", "전체", "열림", "병합됨", "일치하는 풀 리퀘스트가 없습니다.", "스냅샷을 사용할 수 없습니다.", "번호, 제목 또는 브랜치로 검색"],
        "nl": ["Werkbord", "Historische momentopname van het web, geen actuele GitHub-status. De oorspronkelijke titels blijven behouden.", "Datum van momentopname", "Gebied", "Status in momentopname", "Alle", "Open", "Samengevoegd", "Geen overeenkomende pull requests.", "De momentopname is niet beschikbaar.", "Zoeken op nummer, titel of branch"],
        "pt": ["Quadro de trabalho", "Registo histórico da web, não o estado do GitHub em tempo real. São apresentados os títulos originais.", "Data do registo", "Área", "Estado no registo", "Todos", "Aberta", "Integrada", "Nenhum pedido de integração correspondente.", "O registo não está disponível.", "Pesquisar por número, título ou ramo"],
        "ru": ["Доска работ", "Исторический снимок веб-версии, а не текущий статус GitHub. Названия сохранены в оригинале.", "Дата снимка", "Область", "Статус на дату снимка", "Все", "Открыт", "Слит", "Подходящих запросов на слияние нет.", "Снимок недоступен.", "Поиск по номеру, названию или ветке"],
        "tr": ["Çalışma panosu", "Web sürümünün geçmiş kaydıdır, GitHub'ın anlık durumu değildir. Özgün başlıklar korunur.", "Kayıt tarihi", "Alan", "Kayıttaki durum", "Tümü", "Açık", "Birleştirildi", "Eşleşen çekme isteği yok.", "Geçmiş kayıt kullanılamıyor.", "Numaraya, başlığa veya dala göre ara"],
        "vi": ["Bảng công việc", "Bản ghi lịch sử từ web, không phải trạng thái GitHub trực tiếp. Tiêu đề gốc được giữ nguyên.", "Ngày ghi nhận", "Lĩnh vực", "Trạng thái lúc ghi nhận", "Tất cả", "Đang mở", "Đã hợp nhất", "Không có yêu cầu kéo phù hợp.", "Không có bản ghi lịch sử.", "Tìm theo số, tiêu đề hoặc nhánh"],
        "zh-Hans": ["工作看板", "这是 Web 版的历史快照，而非 GitHub 的实时状态。条目保留原始标题。", "快照日期", "领域", "快照中的状态", "全部", "开放", "已合并", "没有匹配的拉取请求。", "无法读取快照。", "按编号、标题或分支搜索"]
    ]
}
