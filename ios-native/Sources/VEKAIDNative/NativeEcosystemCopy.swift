import Foundation

enum NativeEcosystemCopy {
    enum Key: Int, CaseIterable {
        case title, catalog, source, selector, projects, agents, registry, empty, scope
        case status, roles, mission, inputs, outputs, sample, playbook, folders, documents, unavailable, search, referenceType, allReferences, resultsShown
    }

    static func text(_ key: Key, _ code: String) -> String {
        row(rows[code] ?? english)[key.rawValue]
    }

    static var supported: Set<String> { Set(rows.keys) }

    static func isComplete(_ code: String) -> Bool {
        guard let value = rows[code] else { return false }
        let fields = row(value)
        return fields.count == Key.allCases.count && fields.allSatisfy { !$0.isEmpty }
    }

    private static func row(_ value: String) -> [String] {
        value.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
    }

    private static let english = "Ecosystem|Offline catalog|Source snapshot. Content remains in its original language; roles do not indicate live activity.|Browse|Projects|Agents|Registry|No results.|Scope|Priority and source status|Documented roles|Mission|Inputs|Expected results|Example|Offline public playbook|Reference folders|Documentation entries|The offline catalog is unavailable.|Search the catalog|Reference type|Folders and files|Results shown"
    private static let rows = [
        "en": english,
        "fr": "Écosystème|Catalogue hors ligne|Référence archivée. Le contenu garde sa langue d’origine ; les rôles n’indiquent pas d’activité en direct.|Parcours|Projets|Agents|Registre|Aucun résultat.|Périmètre|Priorité et état de la référence|Rôles documentés|Mission|Entrées|Résultats attendus|Exemple|Référentiel public hors ligne|Dossiers de référence|Entrées de documentation|Le catalogue hors ligne n’est pas accessible.|Rechercher dans le catalogue|Type de référence|Dossiers et fichiers|Résultats affichés",
        "ar": "المنظومة|دليل دون اتصال|لقطة مرجعية. يبقى المحتوى بلغته الأصلية، ولا تشير الأدوار إلى نشاط مباشر.|تصفح|المشاريع|الوكلاء|السجل|لا توجد نتائج.|النطاق|الأولوية وحالة المصدر|الأدوار الموثقة|المهمة|المدخلات|النتائج المتوقعة|مثال|دليل عام دون اتصال|المجلدات المرجعية|مدخلات التوثيق|الدليل دون اتصال غير متاح.|ابحث في الدليل|نوع المرجع|المجلدات والملفات|النتائج المعروضة",
        "de": "Ökosystem|Offline-Katalog|Archivierter Stand. Inhalte bleiben in der Originalsprache; Rollen zeigen keine Live-Aktivität.|Durchsuchen|Projekte|Agenten|Verzeichnis|Keine Ergebnisse.|Umfang|Priorität und Quellenstatus|Dokumentierte Rollen|Aufgabe|Eingaben|Erwartete Ergebnisse|Beispiel|Öffentliches Offline-Handbuch|Referenzordner|Dokumentationseinträge|Der Offline-Katalog ist nicht verfügbar.|Katalog durchsuchen|Art der Referenz|Ordner und Dateien|Angezeigte Ergebnisse",
        "es": "Ecosistema|Catálogo sin conexión|Referencia archivada. El contenido conserva su idioma original; los roles no indican actividad en directo.|Explorar|Proyectos|Agentes|Registro|Sin resultados.|Alcance|Prioridad y estado de la fuente|Roles documentados|Misión|Entradas|Resultados esperados|Ejemplo|Guía pública sin conexión|Carpetas de referencia|Entradas de documentación|El catálogo sin conexión no está disponible.|Buscar en el catálogo|Tipo de referencia|Carpetas y archivos|Resultados mostrados",
        "hi": "परितंत्र|ऑफ़लाइन कैटलॉग|संग्रहीत संदर्भ। सामग्री मूल भाषा में है; भूमिकाएँ लाइव गतिविधि नहीं दर्शातीं।|देखें|प्रोजेक्ट|एजेंट|रजिस्टर|कोई नतीजा नहीं।|दायरा|प्राथमिकता और स्रोत की स्थिति|दर्ज भूमिकाएँ|मिशन|इनपुट|अपेक्षित नतीजे|उदाहरण|सार्वजनिक ऑफ़लाइन मार्गदर्शिका|संदर्भ फ़ोल्डर|दस्तावेज़ प्रविष्टियाँ|ऑफ़लाइन कैटलॉग उपलब्ध नहीं है।|कैटलॉग में खोजें|संदर्भ का प्रकार|फ़ोल्डर और फ़ाइलें|दिखाए गए नतीजे",
        "id": "Ekosistem|Katalog luring|Arsip referensi. Isi tetap dalam bahasa asli; peran tidak menunjukkan aktivitas langsung.|Jelajahi|Proyek|Agen|Registri|Tidak ada hasil.|Cakupan|Prioritas dan status sumber|Peran terdokumentasi|Misi|Masukan|Hasil yang diharapkan|Contoh|Panduan publik luring|Folder referensi|Entri dokumentasi|Katalog luring tidak tersedia.|Cari di katalog|Jenis referensi|Folder dan file|Hasil ditampilkan",
        "it": "Ecosistema|Catalogo offline|Riferimento archiviato. I contenuti restano in lingua originale; i ruoli non indicano attività in tempo reale.|Esplora|Progetti|Agenti|Registro|Nessun risultato.|Ambito|Priorità e stato della fonte|Ruoli documentati|Missione|Input|Risultati attesi|Esempio|Guida pubblica offline|Cartelle di riferimento|Voci della documentazione|Il catalogo offline non è disponibile.|Cerca nel catalogo|Tipo di riferimento|Cartelle e file|Risultati mostrati",
        "ja": "エコシステム|オフラインカタログ|保存された参照情報です。内容は原文のままで、役割はリアルタイムの稼働状況を示しません。|参照|プロジェクト|エージェント|登録簿|結果がありません。|対象範囲|優先度と参照元の状態|記録された役割|ミッション|入力|期待する結果|例|公開オフラインガイド|参照フォルダ|ドキュメント項目|オフラインカタログを利用できません。|カタログを検索|参照の種類|フォルダとファイル|表示件数",
        "ko": "에코시스템|오프라인 카탈로그|보관된 참고 자료입니다. 내용은 원문 그대로이며 역할은 실시간 활동을 나타내지 않습니다.|탐색|프로젝트|에이전트|등록부|검색 결과가 없습니다.|범위|우선순위와 출처 상태|문서화된 역할|미션|입력|예상 결과|예시|오프라인 공개 안내서|참조 폴더|문서 항목|오프라인 카탈로그를 사용할 수 없습니다.|카탈로그 검색|참조 유형|폴더와 파일|표시된 결과",
        "nl": "Ecosysteem|Offlinecatalogus|Gearchiveerde bron. Inhoud blijft in de oorspronkelijke taal; rollen tonen geen liveactiviteit.|Verkennen|Projecten|Agenten|Register|Geen resultaten.|Reikwijdte|Prioriteit en bronstatus|Gedocumenteerde rollen|Missie|Invoer|Verwachte resultaten|Voorbeeld|Openbare offlinehandleiding|Referentiemappen|Documentatie-items|De offlinecatalogus is niet beschikbaar.|Zoeken in de catalogus|Type referentie|Mappen en bestanden|Getoonde resultaten",
        "pt": "Ecossistema|Catálogo offline|Referência arquivada. O conteúdo permanece no idioma original; os papéis não indicam atividade em tempo real.|Explorar|Projetos|Agentes|Registo|Sem resultados.|Âmbito|Prioridade e estado da fonte|Papéis documentados|Missão|Entradas|Resultados esperados|Exemplo|Guia público offline|Pastas de referência|Entradas de documentação|O catálogo offline não está disponível.|Pesquisar no catálogo|Tipo de referência|Pastas e ficheiros|Resultados apresentados",
        "ru": "Экосистема|Офлайн-каталог|Архивный снимок. Материалы остаются на языке оригинала; роли не показывают текущую активность.|Обзор|Проекты|Агенты|Реестр|Ничего не найдено.|Область|Приоритет и статус источника|Документированные роли|Задача|Входные данные|Ожидаемые результаты|Пример|Общедоступное офлайн-руководство|Справочные папки|Разделы документации|Офлайн-каталог недоступен.|Поиск по каталогу|Тип ссылки|Папки и файлы|Показанные результаты",
        "tr": "Ekosistem|Çevrimdışı katalog|Arşivlenmiş kaynak. İçerik özgün dilinde kalır; roller canlı etkinlik göstermez.|Göz at|Projeler|Ajanlar|Kayıt|Sonuç yok.|Kapsam|Öncelik ve kaynak durumu|Belgelenen roller|Görev|Girdiler|Beklenen sonuçlar|Örnek|Herkese açık çevrimdışı kılavuz|Referans klasörleri|Belge girdileri|Çevrimdışı katalog kullanılamıyor.|Katalogda ara|Referans türü|Klasörler ve dosyalar|Gösterilen sonuçlar",
        "vi": "Hệ sinh thái|Danh mục ngoại tuyến|Bản lưu tham chiếu. Nội dung giữ nguyên ngôn ngữ gốc; vai trò không thể hiện hoạt động trực tiếp.|Duyệt|Dự án|Tác nhân|Sổ đăng ký|Không có kết quả.|Phạm vi|Ưu tiên và trạng thái nguồn|Vai trò đã ghi nhận|Nhiệm vụ|Đầu vào|Kết quả mong đợi|Ví dụ|Hướng dẫn công khai ngoại tuyến|Thư mục tham chiếu|Mục tài liệu|Danh mục ngoại tuyến không khả dụng.|Tìm trong danh mục|Loại tham chiếu|Thư mục và tệp|Kết quả hiển thị",
        "zh-Hans": "生态系统|离线目录|已归档的参考快照。内容保留原始语言；角色不代表实时活动。|浏览|项目|智能体|登记册|没有结果。|范围|优先级与来源状态|已记录的角色|任务|输入|预期结果|示例|离线公开指南|参考文件夹|文档条目|离线目录不可用。|搜索目录|参考类型|文件夹和文件|显示结果"
    ]
}
