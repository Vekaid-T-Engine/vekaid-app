import Foundation

enum NativeLiveCopy {
    enum Key: Int, CaseIterable {
        case unpaired, unknown, present, absent, limited, available, occupied, usage, reset, temperature
        case hardware, privateConnection, disconnect, connecting, received, readOnly, storage, providers, unavailable
        case keyRejected, offline, stale, refresh, provenance
    }

    static func text(_ key: Key, _ locale: String) -> String {
        if let row = labels[locale], row.count == Key.allCases.count { return row[key.rawValue] }
        return labels["en"]?[key.rawValue] ?? ""
    }

    static func hasCompleteCopy(_ locale: String) -> Bool {
        guard let row = labels[locale], row.count == Key.allCases.count else { return false }
        return row.allSatisfy { !$0.isEmpty }
    }

    // Shared labels come from web live-locales.js at main 4ed08898.
    private static let labels: [String: [String]] = [
        "fr": [
            "Aucune source connectée", "Inconnu", "Processus détecté, activité inconnue", "Processus non détecté",
            "Limité", "Disponible selon la source", "Occupé selon la source", "Dernière utilisation :",
            "Renouvellement annoncé :", "Température GPU", "Matériel", "Connexion privée",
            "Déconnecter", "Connexion en cours…", "Dernier relevé reçu", "Lecture seule · aucune commande distante",
            "Stockage", "IA / Agents", "Relevé Windows indisponible ou invalide. Nouvelle tentative automatique.", "Clé de lecture refusée ou expirée. Utilisez une nouvelle invitation.",
            "Rapport Windows hors ligne", "Relevé ancien", "Actualiser le relevé", "États déclarés par le PC ; ils ne prouvent pas l’activité d’un compte."
        ],
        "en": [
            "No source connected", "Unknown", "Process detected, activity unknown", "Process not detected",
            "Limited", "Available according to source", "Busy according to source", "Last usage:",
            "Reported reset:", "GPU temperature", "Hardware", "Private connection",
            "Disconnect", "Connecting…", "Last snapshot received", "Read only · no remote command",
            "Storage", "AI / Agents", "Windows snapshot unavailable or invalid. Retrying automatically.", "Read-only key rejected or expired. Use a new invitation.",
            "Offline Windows report", "Stale snapshot", "Refresh snapshot", "States reported by the PC; they do not prove account activity."
        ],
        "de": [
            "Keine Quelle verbunden", "Unbekannt", "Prozess erkannt, Aktivität unbekannt", "Prozess nicht erkannt",
            "Begrenzt", "Laut Quelle verfügbar", "Laut Quelle beschäftigt", "Letzte Nutzung:",
            "Gemeldete Rücksetzung:", "GPU-Temperatur", "Hardware", "Private Verbindung",
            "Trennen", "Verbindung wird hergestellt…", "Letzte Messung empfangen", "Nur Lesen · keine Fernbefehle",
            "Speicher", "KI / Agenten", "Windows-Bericht fehlt oder ist ungültig. Neuer Versuch startet automatisch.", "Leseschlüssel abgelehnt oder abgelaufen. Verwende eine neue Einladung.",
            "Offline-Windows-Bericht", "Veralteter Messwert", "Messwert aktualisieren", "Vom PC gemeldete Zustände belegen keine Kontoaktivität."
        ],
        "zh-Hans": [
            "未连接数据源", "未知", "检测到进程，活动未知", "未检测到进程",
            "受限", "据来源显示可用", "据来源显示忙碌", "最近用量：",
            "报告的重置时间：", "GPU 温度", "硬件", "私密连接",
            "断开", "正在连接…", "已收到最新快照", "只读 · 无远程命令",
            "存储", "AI / 智能体", "Windows 报告不可用或无效。将自动重试。", "只读密钥被拒绝或已过期。请使用新邀请。",
            "离线 Windows 报告", "旧快照", "刷新快照", "这些是电脑报告的状态，不能证明账户正在活动。"
        ],
        "es": [
            "Sin fuente conectada", "Desconocido", "Proceso detectado, actividad desconocida", "Proceso no detectado",
            "Limitado", "Disponible según la fuente", "Ocupado según la fuente", "Último uso:",
            "Renovación indicada:", "Temperatura GPU", "Hardware", "Conexión privada",
            "Desconectar", "Conectando…", "Último informe recibido", "Solo lectura · sin comandos remotos",
            "Almacenamiento", "IA / Agentes", "Informe de Windows no disponible o no válido. Se reintentará automáticamente.", "Clave de lectura rechazada o caducada. Usa una invitación nueva.",
            "Informe de Windows sin conexión", "Lectura obsoleta", "Actualizar lectura", "Los estados informados por el PC no demuestran actividad de la cuenta."
        ],
        "it": [
            "Nessuna fonte connessa", "Sconosciuto", "Processo rilevato, attività ignota", "Processo non rilevato",
            "Limitato", "Disponibile secondo la fonte", "Occupato secondo la fonte", "Ultimo utilizzo:",
            "Ripristino indicato:", "Temperatura GPU", "Hardware", "Connessione privata",
            "Disconnetti", "Connessione in corso…", "Ultimo report ricevuto", "Sola lettura · nessun comando remoto",
            "Archiviazione", "IA / Agenti", "Rapporto Windows non disponibile o non valido. Nuovo tentativo automatico.", "Chiave di sola lettura rifiutata o scaduta. Usa un nuovo invito.",
            "Rapporto Windows offline", "Rilevazione non recente", "Aggiorna rilevazione", "Gli stati segnalati dal PC non dimostrano l’attività di un account."
        ],
        "pt": [
            "Nenhuma fonte ligada", "Desconhecido", "Processo detetado, atividade desconhecida", "Processo não detetado",
            "Limitado", "Disponível segundo a fonte", "Ocupado segundo a fonte", "Última utilização:",
            "Renovação indicada:", "Temperatura GPU", "Hardware", "Ligação privada",
            "Desligar", "A ligar…", "Último relatório recebido", "Só leitura · sem comandos remotos",
            "Armazenamento", "IA / Agentes", "Relatório do Windows indisponível ou inválido. Nova tentativa automática.", "Chave de leitura recusada ou expirada. Use um novo convite.",
            "Relatório Windows offline", "Registo desatualizado", "Atualizar registo", "Os estados reportados pelo PC não provam atividade da conta."
        ],
        "ja": [
            "接続済みソースなし", "不明", "プロセス検出、活動不明", "プロセス未検出",
            "制限中", "ソースによると利用可能", "ソースによると処理中", "直近の使用量：",
            "報告されたリセット：", "GPU 温度", "ハードウェア", "プライベート接続",
            "切断", "接続中…", "最新測定を受信", "読み取り専用 · リモート命令なし",
            "ストレージ", "AI / エージェント", "Windows レポートが利用できないか無効です。自動で再試行します。", "読み取り専用キーが拒否されたか期限切れです。新しい招待を使用してください。",
            "オフラインのWindowsレポート", "古いスナップショット", "スナップショットを更新", "PCが報告した状態であり、アカウントの活動を証明するものではありません。"
        ],
        "ko": [
            "연결된 소스 없음", "알 수 없음", "프로세스 감지, 활동 불명", "프로세스 미감지",
            "제한됨", "출처 기준 사용 가능", "출처 기준 사용 중", "최근 사용량:",
            "보고된 초기화:", "GPU 온도", "하드웨어", "비공개 연결",
            "연결 해제", "연결 중…", "최근 측정 수신", "읽기 전용 · 원격 명령 없음",
            "저장공간", "AI / 에이전트", "Windows 보고서가 없거나 잘못되었습니다. 자동으로 다시 시도합니다.", "읽기 전용 키가 거부되었거나 만료되었습니다. 새 초대를 사용하세요.",
            "오프라인 Windows 보고서", "오래된 스냅샷", "스냅샷 새로 고침", "PC가 보고한 상태이며 계정 활동을 입증하지 않습니다."
        ],
        "ar": [
            "لا يوجد مصدر متصل", "غير معروف", "تم رصد العملية، النشاط غير معروف", "لم تُرصد العملية",
            "محدود", "متاح بحسب المصدر", "مشغول بحسب المصدر", "آخر استخدام:",
            "موعد التجديد المعلن:", "حرارة GPU", "الأجهزة", "اتصال خاص",
            "قطع الاتصال", "جارٍ الاتصال…", "تم تلقي آخر رصد", "قراءة فقط · لا أوامر عن بعد",
            "التخزين", "الذكاء الاصطناعي / الوكلاء", "تقرير ويندوز غير متاح أو غير صالح. ستتم إعادة المحاولة تلقائيًا.", "رُفض مفتاح القراءة أو انتهت صلاحيته. استخدم دعوة جديدة.",
            "تقرير Windows دون اتصال", "لقطة قديمة", "تحديث اللقطة", "هذه حالات أبلغ عنها الكمبيوتر ولا تثبت نشاط الحساب."
        ],
        "ru": [
            "Нет подключенного источника", "Неизвестно", "Процесс обнаружен, активность неизвестна", "Процесс не обнаружен",
            "Ограничено", "Доступно по данным источника", "Занято по данным источника", "Последнее использование:",
            "Заявленный сброс:", "Температура GPU", "Оборудование", "Частное подключение",
            "Отключить", "Подключение…", "Последний снимок получен", "Только чтение · без удалённых команд",
            "Хранилище", "ИИ / Агенты", "Отчёт Windows недоступен или недействителен. Повторная попытка автоматически.", "Ключ чтения отклонён или истёк. Используйте новое приглашение.",
            "Отчёт Windows офлайн", "Устаревший снимок", "Обновить снимок", "Состояния переданы ПК и не доказывают активность аккаунта."
        ],
        "hi": [
            "कोई स्रोत जुड़ा नहीं", "अज्ञात", "प्रक्रिया मिली, गतिविधि अज्ञात", "प्रक्रिया नहीं मिली",
            "सीमित", "स्रोत के अनुसार उपलब्ध", "स्रोत के अनुसार व्यस्त", "अंतिम उपयोग:",
            "बताया गया रीसेट:", "GPU तापमान", "हार्डवेयर", "निजी कनेक्शन",
            "डिस्कनेक्ट करें", "कनेक्ट हो रहा है…", "अंतिम रिपोर्ट प्राप्त", "केवल पढ़ना · कोई दूरस्थ आदेश नहीं",
            "भंडारण", "AI / एजेंट", "Windows रिपोर्ट उपलब्ध नहीं है या अमान्य है। अपने आप दोबारा प्रयास होगा।", "रीड-ओनली कुंजी अस्वीकार हुई या समाप्त हो गई। नया आमंत्रण इस्तेमाल करें।",
            "ऑफ़लाइन Windows रिपोर्ट", "पुराना स्नैपशॉट", "स्नैपशॉट ताज़ा करें", "ये स्थितियाँ PC ने बताई हैं; इनसे खाते की गतिविधि सिद्ध नहीं होती।"
        ],
        "tr": [
            "Bağlı kaynak yok", "Bilinmiyor", "İşlem bulundu, etkinlik bilinmiyor", "İşlem bulunamadı",
            "Sınırlı", "Kaynağa göre kullanılabilir", "Kaynağa göre meşgul", "Son kullanım:",
            "Bildirilen sıfırlama:", "GPU sıcaklığı", "Donanım", "Özel bağlantı",
            "Bağlantıyı kes", "Bağlanıyor…", "Son ölçüm alındı", "Salt okunur · uzak komut yok",
            "Depolama", "YZ / Ajanlar", "Windows raporu yok veya geçersiz. Otomatik olarak yeniden deneniyor.", "Salt okunur anahtar reddedildi veya süresi doldu. Yeni bir davet kullanın.",
            "Çevrimdışı Windows raporu", "Eski anlık görüntü", "Anlık görüntüyü yenile", "Durumlar bilgisayar tarafından bildirilir; hesap etkinliğini kanıtlamaz."
        ],
        "vi": [
            "Chưa kết nối nguồn", "Không rõ", "Phát hiện tiến trình, chưa rõ hoạt động", "Không phát hiện tiến trình",
            "Bị giới hạn", "Khả dụng theo nguồn", "Đang bận theo nguồn", "Mức sử dụng cuối:",
            "Thời điểm đặt lại được báo:", "Nhiệt độ GPU", "Phần cứng", "Kết nối riêng tư",
            "Ngắt kết nối", "Đang kết nối…", "Đã nhận báo cáo mới nhất", "Chỉ đọc · không có lệnh từ xa",
            "Lưu trữ", "AI / Tác nhân", "Báo cáo Windows không có hoặc không hợp lệ. Đang tự động thử lại.", "Khóa chỉ đọc bị từ chối hoặc hết hạn. Hãy dùng lời mời mới.",
            "Báo cáo Windows ngoại tuyến", "Ảnh chụp trạng thái đã cũ", "Làm mới ảnh chụp trạng thái", "Trạng thái do máy tính báo; không chứng minh tài khoản đang hoạt động."
        ],
        "nl": [
            "Geen bron verbonden", "Onbekend", "Proces gevonden, activiteit onbekend", "Proces niet gevonden",
            "Beperkt", "Beschikbaar volgens bron", "Bezet volgens bron", "Laatste gebruik:",
            "Gemelde reset:", "GPU-temperatuur", "Hardware", "Privéverbinding",
            "Verbreken", "Verbinden…", "Laatste meting ontvangen", "Alleen lezen · geen externe opdrachten",
            "Opslag", "AI / Agenten", "Windows-rapport ontbreekt of is ongeldig. Er wordt automatisch opnieuw geprobeerd.", "Leessleutel geweigerd of verlopen. Gebruik een nieuwe uitnodiging.",
            "Offline Windows-rapport", "Verouderde momentopname", "Momentopname vernieuwen", "De pc meldt deze statussen; ze bewijzen geen accountactiviteit."
        ],
        "id": [
            "Tidak ada sumber terhubung", "Tidak diketahui", "Proses terdeteksi, aktivitas tidak diketahui", "Proses tidak terdeteksi",
            "Terbatas", "Tersedia menurut sumber", "Sibuk menurut sumber", "Penggunaan terakhir:",
            "Reset yang dilaporkan:", "Suhu GPU", "Perangkat keras", "Koneksi privat",
            "Putuskan", "Menghubungkan…", "Laporan terakhir diterima", "Hanya baca · tanpa perintah jarak jauh",
            "Penyimpanan", "AI / Agen", "Laporan Windows tidak tersedia atau tidak valid. Mencoba ulang secara otomatis.", "Kunci hanya-baca ditolak atau kedaluwarsa. Gunakan undangan baru.",
            "Laporan Windows luring", "Cuplikan kedaluwarsa", "Perbarui cuplikan", "Status dilaporkan oleh PC; status ini tidak membuktikan aktivitas akun."
        ],
    ]
}
