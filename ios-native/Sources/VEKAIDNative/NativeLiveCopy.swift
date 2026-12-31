import Foundation

enum NativeLiveCopy {
    enum Key: Int, CaseIterable {
        case unpaired, unknown, present, absent, limited, available, occupied, usage, reset, temperature
        case hardware, privateConnection, disconnect, connecting, received, readOnly, storage, providers, unavailable
        case keyRejected, offline, stale, refresh, provenance, timedOut
        case invitation, scanCamera, scanPhoto, pair, found, invalidQR, keyRemovalFailed, pairFailed, disconnected
        case cameraPermission, scannerInstruction, scannerTitle, closeScanner, scannerUnavailable
    }

    static func text(_ key: Key, _ locale: String) -> String {
        let pairingOffset = Key.invitation.rawValue
        if key.rawValue >= pairingOffset {
            return (pairingLabels[locale] ?? pairingLabels["en"]!)[key.rawValue - pairingOffset]
        }
        return (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    static func hasCompleteCopy(_ locale: String) -> Bool {
        guard let row = labels[locale], row.count == Key.invitation.rawValue,
              let pairing = pairingLabels[locale], row.count + pairing.count == Key.allCases.count else { return false }
        return (row + pairing).allSatisfy { !$0.isEmpty }
    }

    // Shared labels come from web live-locales.js at main 4ed08898.
    private static let labels: [String: [String]] = [
        "fr": [
            "Aucune source connectée", "Inconnu", "Processus détecté, activité inconnue", "Processus non détecté",
            "Limité", "Disponible selon la source", "Occupé selon la source", "Dernière utilisation :",
            "Renouvellement annoncé :", "Température GPU", "Matériel", "Connexion privée",
            "Déconnecter", "Connexion en cours…", "Dernier relevé reçu", "Lecture seule · aucune commande distante",
            "Stockage", "IA / Agents", "Relevé Windows indisponible ou invalide. Nouvelle tentative automatique.", "Clé de lecture refusée ou expirée. Utilisez une nouvelle invitation.",
            "Rapport Windows hors ligne", "Relevé ancien", "Actualiser le relevé", "États déclarés par le PC ; ils ne prouvent pas l’activité d’un compte.", "Délai dépassé. Nouvelle tentative automatique."
        ],
        "en": [
            "No source connected", "Unknown", "Process detected, activity unknown", "Process not detected",
            "Limited", "Available according to source", "Busy according to source", "Last usage:",
            "Reported reset:", "GPU temperature", "Hardware", "Private connection",
            "Disconnect", "Connecting…", "Last snapshot received", "Read only · no remote command",
            "Storage", "AI / Agents", "Windows snapshot unavailable or invalid. Retrying automatically.", "Read-only key rejected or expired. Use a new invitation.",
            "Offline Windows report", "Stale snapshot", "Refresh snapshot", "States reported by the PC; they do not prove account activity.", "Timed out. Retrying automatically."
        ],
        "de": [
            "Keine Quelle verbunden", "Unbekannt", "Prozess erkannt, Aktivität unbekannt", "Prozess nicht erkannt",
            "Begrenzt", "Laut Quelle verfügbar", "Laut Quelle beschäftigt", "Letzte Nutzung:",
            "Gemeldete Rücksetzung:", "GPU-Temperatur", "Hardware", "Private Verbindung",
            "Trennen", "Verbindung wird hergestellt…", "Letzte Messung empfangen", "Nur Lesen · keine Fernbefehle",
            "Speicher", "KI / Agenten", "Windows-Bericht fehlt oder ist ungültig. Neuer Versuch startet automatisch.", "Leseschlüssel abgelehnt oder abgelaufen. Verwende eine neue Einladung.",
            "Offline-Windows-Bericht", "Veralteter Messwert", "Messwert aktualisieren", "Vom PC gemeldete Zustände belegen keine Kontoaktivität.", "Zeitlimit überschritten. Neuer Versuch startet automatisch."
        ],
        "zh-Hans": [
            "未连接数据源", "未知", "检测到进程，活动未知", "未检测到进程",
            "受限", "据来源显示可用", "据来源显示忙碌", "最近用量：",
            "报告的重置时间：", "GPU 温度", "硬件", "私密连接",
            "断开", "正在连接…", "已收到最新快照", "只读 · 无远程命令",
            "存储", "AI / 智能体", "Windows 报告不可用或无效。将自动重试。", "只读密钥被拒绝或已过期。请使用新邀请。",
            "离线 Windows 报告", "旧快照", "刷新快照", "这些是电脑报告的状态，不能证明账户正在活动。", "连接超时。将自动重试。"
        ],
        "es": [
            "Sin fuente conectada", "Desconocido", "Proceso detectado, actividad desconocida", "Proceso no detectado",
            "Limitado", "Disponible según la fuente", "Ocupado según la fuente", "Último uso:",
            "Renovación indicada:", "Temperatura GPU", "Hardware", "Conexión privada",
            "Desconectar", "Conectando…", "Último informe recibido", "Solo lectura · sin comandos remotos",
            "Almacenamiento", "IA / Agentes", "Informe de Windows no disponible o no válido. Se reintentará automáticamente.", "Clave de lectura rechazada o caducada. Usa una invitación nueva.",
            "Informe de Windows sin conexión", "Lectura obsoleta", "Actualizar lectura", "Los estados informados por el PC no demuestran actividad de la cuenta.", "Tiempo de espera agotado. Se reintentará automáticamente."
        ],
        "it": [
            "Nessuna fonte connessa", "Sconosciuto", "Processo rilevato, attività ignota", "Processo non rilevato",
            "Limitato", "Disponibile secondo la fonte", "Occupato secondo la fonte", "Ultimo utilizzo:",
            "Ripristino indicato:", "Temperatura GPU", "Hardware", "Connessione privata",
            "Disconnetti", "Connessione in corso…", "Ultimo report ricevuto", "Sola lettura · nessun comando remoto",
            "Archiviazione", "IA / Agenti", "Rapporto Windows non disponibile o non valido. Nuovo tentativo automatico.", "Chiave di sola lettura rifiutata o scaduta. Usa un nuovo invito.",
            "Rapporto Windows offline", "Rilevazione non recente", "Aggiorna rilevazione", "Gli stati segnalati dal PC non dimostrano l’attività di un account.", "Tempo scaduto. Nuovo tentativo automatico."
        ],
        "pt": [
            "Nenhuma fonte ligada", "Desconhecido", "Processo detetado, atividade desconhecida", "Processo não detetado",
            "Limitado", "Disponível segundo a fonte", "Ocupado segundo a fonte", "Última utilização:",
            "Renovação indicada:", "Temperatura GPU", "Hardware", "Ligação privada",
            "Desligar", "A ligar…", "Último relatório recebido", "Só leitura · sem comandos remotos",
            "Armazenamento", "IA / Agentes", "Relatório do Windows indisponível ou inválido. Nova tentativa automática.", "Chave de leitura recusada ou expirada. Use um novo convite.",
            "Relatório Windows offline", "Registo desatualizado", "Atualizar registo", "Os estados reportados pelo PC não provam atividade da conta.", "Tempo limite excedido. Nova tentativa automática."
        ],
        "ja": [
            "接続済みソースなし", "不明", "プロセス検出、活動不明", "プロセス未検出",
            "制限中", "ソースによると利用可能", "ソースによると処理中", "直近の使用量：",
            "報告されたリセット：", "GPU 温度", "ハードウェア", "プライベート接続",
            "切断", "接続中…", "最新測定を受信", "読み取り専用 · リモート命令なし",
            "ストレージ", "AI / エージェント", "Windows レポートが利用できないか無効です。自動で再試行します。", "読み取り専用キーが拒否されたか期限切れです。新しい招待を使用してください。",
            "オフラインのWindowsレポート", "古いスナップショット", "スナップショットを更新", "PCが報告した状態であり、アカウントの活動を証明するものではありません。", "接続がタイムアウトしました。自動で再試行します。"
        ],
        "ko": [
            "연결된 소스 없음", "알 수 없음", "프로세스 감지, 활동 불명", "프로세스 미감지",
            "제한됨", "출처 기준 사용 가능", "출처 기준 사용 중", "최근 사용량:",
            "보고된 초기화:", "GPU 온도", "하드웨어", "비공개 연결",
            "연결 해제", "연결 중…", "최근 측정 수신", "읽기 전용 · 원격 명령 없음",
            "저장공간", "AI / 에이전트", "Windows 보고서가 없거나 잘못되었습니다. 자동으로 다시 시도합니다.", "읽기 전용 키가 거부되었거나 만료되었습니다. 새 초대를 사용하세요.",
            "오프라인 Windows 보고서", "오래된 스냅샷", "스냅샷 새로 고침", "PC가 보고한 상태이며 계정 활동을 입증하지 않습니다.", "연결 시간이 초과되었습니다. 자동으로 다시 시도합니다."
        ],
        "ar": [
            "لا يوجد مصدر متصل", "غير معروف", "تم رصد العملية، النشاط غير معروف", "لم تُرصد العملية",
            "محدود", "متاح بحسب المصدر", "مشغول بحسب المصدر", "آخر استخدام:",
            "موعد التجديد المعلن:", "حرارة GPU", "الأجهزة", "اتصال خاص",
            "قطع الاتصال", "جارٍ الاتصال…", "تم تلقي آخر رصد", "قراءة فقط · لا أوامر عن بعد",
            "التخزين", "الذكاء الاصطناعي / الوكلاء", "تقرير ويندوز غير متاح أو غير صالح. ستتم إعادة المحاولة تلقائيًا.", "رُفض مفتاح القراءة أو انتهت صلاحيته. استخدم دعوة جديدة.",
            "تقرير Windows دون اتصال", "لقطة قديمة", "تحديث اللقطة", "هذه حالات أبلغ عنها الكمبيوتر ولا تثبت نشاط الحساب.", "انتهت المهلة. ستتم إعادة المحاولة تلقائيًا."
        ],
        "ru": [
            "Нет подключенного источника", "Неизвестно", "Процесс обнаружен, активность неизвестна", "Процесс не обнаружен",
            "Ограничено", "Доступно по данным источника", "Занято по данным источника", "Последнее использование:",
            "Заявленный сброс:", "Температура GPU", "Оборудование", "Частное подключение",
            "Отключить", "Подключение…", "Последний снимок получен", "Только чтение · без удалённых команд",
            "Хранилище", "ИИ / Агенты", "Отчёт Windows недоступен или недействителен. Повторная попытка автоматически.", "Ключ чтения отклонён или истёк. Используйте новое приглашение.",
            "Отчёт Windows офлайн", "Устаревший снимок", "Обновить снимок", "Состояния переданы ПК и не доказывают активность аккаунта.", "Время ожидания истекло. Повторная попытка автоматически."
        ],
        "hi": [
            "कोई स्रोत जुड़ा नहीं", "अज्ञात", "प्रक्रिया मिली, गतिविधि अज्ञात", "प्रक्रिया नहीं मिली",
            "सीमित", "स्रोत के अनुसार उपलब्ध", "स्रोत के अनुसार व्यस्त", "अंतिम उपयोग:",
            "बताया गया रीसेट:", "GPU तापमान", "हार्डवेयर", "निजी कनेक्शन",
            "डिस्कनेक्ट करें", "कनेक्ट हो रहा है…", "अंतिम रिपोर्ट प्राप्त", "केवल पढ़ना · कोई दूरस्थ आदेश नहीं",
            "भंडारण", "AI / एजेंट", "Windows रिपोर्ट उपलब्ध नहीं है या अमान्य है। अपने आप दोबारा प्रयास होगा।", "रीड-ओनली कुंजी अस्वीकार हुई या समाप्त हो गई। नया आमंत्रण इस्तेमाल करें।",
            "ऑफ़लाइन Windows रिपोर्ट", "पुराना स्नैपशॉट", "स्नैपशॉट ताज़ा करें", "ये स्थितियाँ PC ने बताई हैं; इनसे खाते की गतिविधि सिद्ध नहीं होती।", "समय सीमा पार हुई। अपने आप दोबारा प्रयास होगा।"
        ],
        "tr": [
            "Bağlı kaynak yok", "Bilinmiyor", "İşlem bulundu, etkinlik bilinmiyor", "İşlem bulunamadı",
            "Sınırlı", "Kaynağa göre kullanılabilir", "Kaynağa göre meşgul", "Son kullanım:",
            "Bildirilen sıfırlama:", "GPU sıcaklığı", "Donanım", "Özel bağlantı",
            "Bağlantıyı kes", "Bağlanıyor…", "Son ölçüm alındı", "Salt okunur · uzak komut yok",
            "Depolama", "YZ / Ajanlar", "Windows raporu yok veya geçersiz. Otomatik olarak yeniden deneniyor.", "Salt okunur anahtar reddedildi veya süresi doldu. Yeni bir davet kullanın.",
            "Çevrimdışı Windows raporu", "Eski anlık görüntü", "Anlık görüntüyü yenile", "Durumlar bilgisayar tarafından bildirilir; hesap etkinliğini kanıtlamaz.", "Zaman aşımı. Otomatik olarak yeniden deneniyor."
        ],
        "vi": [
            "Chưa kết nối nguồn", "Không rõ", "Phát hiện tiến trình, chưa rõ hoạt động", "Không phát hiện tiến trình",
            "Bị giới hạn", "Khả dụng theo nguồn", "Đang bận theo nguồn", "Mức sử dụng cuối:",
            "Thời điểm đặt lại được báo:", "Nhiệt độ GPU", "Phần cứng", "Kết nối riêng tư",
            "Ngắt kết nối", "Đang kết nối…", "Đã nhận báo cáo mới nhất", "Chỉ đọc · không có lệnh từ xa",
            "Lưu trữ", "AI / Tác nhân", "Báo cáo Windows không có hoặc không hợp lệ. Đang tự động thử lại.", "Khóa chỉ đọc bị từ chối hoặc hết hạn. Hãy dùng lời mời mới.",
            "Báo cáo Windows ngoại tuyến", "Ảnh chụp trạng thái đã cũ", "Làm mới ảnh chụp trạng thái", "Trạng thái do máy tính báo; không chứng minh tài khoản đang hoạt động.", "Hết thời gian chờ. Đang tự động thử lại."
        ],
        "nl": [
            "Geen bron verbonden", "Onbekend", "Proces gevonden, activiteit onbekend", "Proces niet gevonden",
            "Beperkt", "Beschikbaar volgens bron", "Bezet volgens bron", "Laatste gebruik:",
            "Gemelde reset:", "GPU-temperatuur", "Hardware", "Privéverbinding",
            "Verbreken", "Verbinden…", "Laatste meting ontvangen", "Alleen lezen · geen externe opdrachten",
            "Opslag", "AI / Agenten", "Windows-rapport ontbreekt of is ongeldig. Er wordt automatisch opnieuw geprobeerd.", "Leessleutel geweigerd of verlopen. Gebruik een nieuwe uitnodiging.",
            "Offline Windows-rapport", "Verouderde momentopname", "Momentopname vernieuwen", "De pc meldt deze statussen; ze bewijzen geen accountactiviteit.", "Time-out. Er wordt automatisch opnieuw geprobeerd."
        ],
        "id": [
            "Tidak ada sumber terhubung", "Tidak diketahui", "Proses terdeteksi, aktivitas tidak diketahui", "Proses tidak terdeteksi",
            "Terbatas", "Tersedia menurut sumber", "Sibuk menurut sumber", "Penggunaan terakhir:",
            "Reset yang dilaporkan:", "Suhu GPU", "Perangkat keras", "Koneksi privat",
            "Putuskan", "Menghubungkan…", "Laporan terakhir diterima", "Hanya baca · tanpa perintah jarak jauh",
            "Penyimpanan", "AI / Agen", "Laporan Windows tidak tersedia atau tidak valid. Mencoba ulang secara otomatis.", "Kunci hanya-baca ditolak atau kedaluwarsa. Gunakan undangan baru.",
            "Laporan Windows luring", "Cuplikan kedaluwarsa", "Perbarui cuplikan", "Status dilaporkan oleh PC; status ini tidak membuktikan aktivitas akun.", "Waktu habis. Mencoba ulang secara otomatis."
        ],
    ]
    private static let pairingLabels: [String: [String]] = [
        "fr": ["Lien d’invitation privé", "Scanner un QR avec la caméra", "Lire un QR depuis une photo", "Associer cet appareil", "Invitation détectée. Confirmez l’association.", "Aucune invitation VEKAID valide trouvée dans le QR.", "Impossible d’effacer la clé du trousseau.", "Association impossible. Vérifiez Tailscale et utilisez une nouvelle invitation.", "Appareil dissocié sur cet iPhone.", "Autorisation de la caméra", "Touchez le QR de l’invitation dans le viseur.", "Scanner une invitation", "Fermer", "Caméra indisponible. Fermez cet écran pour choisir une photo du QR ou coller le lien privé."],
        "en": ["Private invitation link", "Scan a QR with the camera", "Read a QR from a photo", "Pair this device", "Invitation detected. Confirm pairing.", "No valid VEKAID invitation found in the QR code.", "Could not remove the key from Keychain.", "Pairing failed. Check Tailscale and use a new invitation.", "Device unpaired on this iPhone.", "Camera permission", "Tap the invitation QR code in the viewfinder.", "Scan an invitation", "Close", "Camera unavailable. Close this screen to choose a photo of the QR code or paste the private link."],
        "ar": ["رابط الدعوة الخاص", "مسح رمز QR بالكاميرا", "قراءة رمز QR من صورة", "إقران هذا الجهاز", "تم العثور على دعوة. أكّد الإقران.", "لا توجد دعوة VEKAID صالحة في رمز QR.", "تعذّر حذف المفتاح من سلسلة المفاتيح.", "تعذّر الإقران. تحقّق من Tailscale واستخدم دعوة جديدة.", "أُلغي إقران الجهاز على هذا الـ iPhone.", "إذن الكاميرا", "اضغط على رمز QR للدعوة في شاشة الكاميرا.", "مسح دعوة", "إغلاق", "الكاميرا غير متاحة. أغلق هذه الشاشة لاختيار صورة للرمز أو للصق الرابط الخاص."],
        "de": ["Privater Einladungslink", "QR-Code mit der Kamera scannen", "QR-Code aus einem Foto lesen", "Dieses Gerät koppeln", "Einladung erkannt. Bestätige die Kopplung.", "Im QR-Code wurde keine gültige VEKAID-Einladung gefunden.", "Der Schlüssel konnte nicht aus dem Schlüsselbund gelöscht werden.", "Kopplung fehlgeschlagen. Prüfe Tailscale und verwende eine neue Einladung.", "Gerät auf diesem iPhone entkoppelt.", "Kameraberechtigung", "Tippe im Sucher auf den QR-Code der Einladung.", "Einladung scannen", "Schließen", "Kamera nicht verfügbar. Schließe diese Ansicht, um ein QR-Foto auszuwählen oder den privaten Link einzufügen."],
        "es": ["Enlace de invitación privado", "Escanear un QR con la cámara", "Leer un QR desde una foto", "Vincular este dispositivo", "Invitación detectada. Confirma la vinculación.", "No se encontró una invitación de VEKAID válida en el código QR.", "No se pudo borrar la clave del llavero.", "No se pudo vincular. Comprueba Tailscale y usa una nueva invitación.", "Dispositivo desvinculado en este iPhone.", "Permiso de cámara", "Toca el QR de la invitación en el visor.", "Escanear una invitación", "Cerrar", "Cámara no disponible. Cierra esta pantalla para elegir una foto del QR o pegar el enlace privado."],
        "hi": ["निजी आमंत्रण लिंक", "कैमरे से QR स्कैन करें", "फ़ोटो से QR पढ़ें", "इस डिवाइस को जोड़ें", "आमंत्रण मिला। डिवाइस जोड़ने की पुष्टि करें।", "QR कोड में मान्य VEKAID आमंत्रण नहीं मिला।", "कीचेन से कुंजी नहीं हट सकी।", "डिवाइस नहीं जुड़ा। Tailscale जाँचें और नया आमंत्रण इस्तेमाल करें।", "इस iPhone पर डिवाइस का जुड़ाव हटा दिया गया।", "कैमरे की अनुमति", "कैमरे की स्क्रीन पर आमंत्रण के QR कोड पर टैप करें।", "आमंत्रण स्कैन करें", "बंद करें", "कैमरा उपलब्ध नहीं है। QR की फ़ोटो चुनने या निजी लिंक पेस्ट करने के लिए इस स्क्रीन को बंद करें।"],
        "id": ["Tautan undangan privat", "Pindai QR dengan kamera", "Baca QR dari foto", "Pasangkan perangkat ini", "Undangan ditemukan. Konfirmasikan pemasangan.", "Tidak ada undangan VEKAID yang valid dalam kode QR.", "Kunci tidak dapat dihapus dari Keychain.", "Pemasangan gagal. Periksa Tailscale dan gunakan undangan baru.", "Perangkat dilepas dari iPhone ini.", "Izin kamera", "Ketuk kode QR undangan di jendela bidik.", "Pindai undangan", "Tutup", "Kamera tidak tersedia. Tutup layar ini untuk memilih foto QR atau menempelkan tautan privat."],
        "it": ["Link di invito privato", "Scansiona un QR con la fotocamera", "Leggi un QR da una foto", "Abbina questo dispositivo", "Invito rilevato. Conferma l’abbinamento.", "Nessun invito VEKAID valido trovato nel codice QR.", "Impossibile rimuovere la chiave dal portachiavi.", "Abbinamento non riuscito. Controlla Tailscale e usa un nuovo invito.", "Dispositivo dissociato da questo iPhone.", "Autorizzazione fotocamera", "Tocca il codice QR dell’invito nel mirino.", "Scansiona un invito", "Chiudi", "Fotocamera non disponibile. Chiudi questa schermata per scegliere una foto del QR o incollare il link privato."],
        "ja": ["プライベート招待リンク", "カメラでQRコードをスキャン", "写真からQRコードを読み取る", "このデバイスをペアリング", "招待を検出しました。ペアリングを確認してください。", "QRコードに有効なVEKAIDの招待が見つかりませんでした。", "キーチェーンからキーを削除できませんでした。", "ペアリングできませんでした。Tailscaleを確認し、新しい招待を使ってください。", "このiPhoneでデバイスのペアリングを解除しました。", "カメラの使用許可", "カメラ画面の招待QRコードをタップしてください。", "招待をスキャン", "閉じる", "カメラを使用できません。この画面を閉じてQRコードの写真を選ぶか、プライベートリンクを貼り付けてください。"],
        "ko": ["비공개 초대 링크", "카메라로 QR 스캔", "사진에서 QR 읽기", "이 기기 페어링", "초대를 찾았습니다. 페어링을 확인하세요.", "QR 코드에 유효한 VEKAID 초대가 없습니다.", "키체인에서 키를 삭제하지 못했습니다.", "페어링에 실패했습니다. Tailscale을 확인하고 새 초대를 사용하세요.", "이 iPhone에서 기기 페어링을 해제했습니다.", "카메라 접근 권한", "뷰파인더에서 초대 QR 코드를 탭하세요.", "초대 스캔", "닫기", "카메라를 사용할 수 없습니다. 이 화면을 닫고 QR 사진을 선택하거나 비공개 링크를 붙여넣으세요."],
        "nl": ["Privé-uitnodigingslink", "Scan een QR-code met de camera", "Lees een QR-code uit een foto", "Dit apparaat koppelen", "Uitnodiging gevonden. Bevestig het koppelen.", "Geen geldige VEKAID-uitnodiging in de QR-code gevonden.", "De sleutel kon niet uit Sleutelhanger worden verwijderd.", "Koppelen mislukt. Controleer Tailscale en gebruik een nieuwe uitnodiging.", "Apparaat ontkoppeld op deze iPhone.", "Cameratoegang", "Tik op de QR-code van de uitnodiging in het camerabeeld.", "Uitnodiging scannen", "Sluiten", "Camera niet beschikbaar. Sluit dit scherm om een QR-foto te kiezen of de privélink te plakken."],
        "pt": ["Ligação privada do convite", "Ler um código QR com a câmara", "Ler um código QR numa fotografia", "Emparelhar este dispositivo", "Convite detetado. Confirma o emparelhamento.", "Não foi encontrado um convite VEKAID válido no código QR.", "Não foi possível remover a chave do porta-chaves.", "Não foi possível emparelhar. Verifica o Tailscale e usa um novo convite.", "Dispositivo desemparelhado neste iPhone.", "Permissão da câmara", "Toca no código QR do convite no visor.", "Ler um convite", "Fechar", "Câmara indisponível. Fecha este ecrã para escolher uma fotografia do código QR ou colar a ligação privada."],
        "ru": ["Приватная ссылка-приглашение", "Сканировать QR-код камерой", "Считать QR-код с фотографии", "Связать это устройство", "Приглашение найдено. Подтвердите связывание.", "В QR-коде нет действительного приглашения VEKAID.", "Не удалось удалить ключ из Связки ключей.", "Не удалось связать устройство. Проверьте Tailscale и используйте новое приглашение.", "Устройство отвязано на этом iPhone.", "Доступ к камере", "Коснитесь QR-кода приглашения в видоискателе.", "Сканировать приглашение", "Закрыть", "Камера недоступна. Закройте этот экран, чтобы выбрать фото QR-кода или вставить приватную ссылку."],
        "tr": ["Özel davet bağlantısı", "Kamerayla QR kodu tara", "Fotoğraftan QR kodu oku", "Bu aygıtı eşleştir", "Davet bulundu. Eşleştirmeyi onaylayın.", "QR kodunda geçerli bir VEKAID daveti bulunamadı.", "Anahtar, Anahtar Zinciri’nden silinemedi.", "Eşleştirme başarısız. Tailscale’i kontrol edin ve yeni bir davet kullanın.", "Bu iPhone’da aygıtın eşleştirmesi kaldırıldı.", "Kamera izni", "Vizördeki davet QR koduna dokunun.", "Daveti tara", "Kapat", "Kamera kullanılamıyor. QR kodunun fotoğrafını seçmek veya özel bağlantıyı yapıştırmak için bu ekranı kapatın."],
        "vi": ["Liên kết mời riêng tư", "Quét mã QR bằng camera", "Đọc mã QR từ ảnh", "Ghép nối thiết bị này", "Đã tìm thấy lời mời. Hãy xác nhận ghép nối.", "Không tìm thấy lời mời VEKAID hợp lệ trong mã QR.", "Không thể xoá khóa khỏi Chuỗi khóa.", "Không thể ghép nối. Hãy kiểm tra Tailscale và dùng lời mời mới.", "Đã hủy ghép nối thiết bị trên iPhone này.", "Quyền truy cập camera", "Chạm vào mã QR của lời mời trong khung ngắm.", "Quét lời mời", "Đóng", "Không dùng được camera. Đóng màn hình này để chọn ảnh mã QR hoặc dán liên kết riêng tư."],
        "zh-Hans": ["私密邀请链接", "用相机扫描二维码", "从照片读取二维码", "配对此设备", "已识别邀请。请确认配对。", "二维码中没有有效的 VEKAID 邀请。", "无法从钥匙串删除密钥。", "配对失败。请检查 Tailscale 并使用新邀请。", "已在此 iPhone 上解除配对。", "相机访问权限", "轻点取景框中的邀请二维码。", "扫描邀请", "关闭", "相机不可用。关闭此页面后，可以选择二维码照片或粘贴私密链接。"],
    ]
}

/// A Bonjour announcement is presence only; it never carries or grants pairing authority.
enum NativeInvitationPresence {
    enum Outcome: Equatable { case searching, detected, timedOut, unavailable }

    static func message(_ outcome: Outcome, french: Bool) -> String {
        switch outcome {
        case .searching:
            return french ? "Recherche sur le réseau local… Le QR de l’étape 3 reste disponible."
                : "Searching the local network… The QR code in step 3 remains available."
        case .detected:
            return french ? "Présence détectée sur le réseau, sans autoriser l’association. Scanne le QR de ton propre PC pour confirmer."
                : "Presence detected on the network; this does not authorize pairing. Scan your own PC’s QR code to confirm."
        case .timedOut:
            return french ? "Aucune annonce détectée dans le délai. Utilise le QR de ton PC à l’étape 3."
                : "No announcement found in time. Use your PC’s QR code in step 3."
        case .unavailable:
            return french ? "Recherche indisponible sur ce réseau. Utilise le QR de ton PC à l’étape 3."
                : "Search unavailable on this network. Use your PC’s QR code in step 3."
        }
    }
}

struct NativeLivePollingPolicy: Equatable {
    var visible: Bool
    var paused: Bool
    var hasCredential: Bool
    var requiresNewInvitation: Bool
    var busy: Bool
    var refreshing: Bool

    var canToggle: Bool { hasCredential && !requiresNewInvitation }
    var shouldPoll: Bool { visible && !paused && canToggle }
    var canRefresh: Bool { !busy && shouldPoll && !refreshing }
}

/// A ticket from an older epoch must be discarded after disconnect or lifecycle invalidation.
struct NativeLiveRequestEpoch: Equatable {
    private(set) var value = 0

    mutating func advance() { value += 1 }
    func isCurrent(_ ticket: Int?) -> Bool { ticket == value }
}

struct NativeLiveSessionLabels {
    let pause: String
    let resume: String
    let paused: String

    static func localized(_ locale: String) -> Self {
        switch locale {
        case "fr": return Self(pause: "Suspendre les actualisations", resume: "Reprendre les actualisations", paused: "Actualisations suspendues")
        case "de": return Self(pause: "Aktualisierungen pausieren", resume: "Aktualisierungen fortsetzen", paused: "Aktualisierungen pausiert")
        case "es": return Self(pause: "Pausar actualizaciones", resume: "Reanudar actualizaciones", paused: "Actualizaciones en pausa")
        case "it": return Self(pause: "Sospendi aggiornamenti", resume: "Riprendi aggiornamenti", paused: "Aggiornamenti sospesi")
        case "pt": return Self(pause: "Pausar atualizações", resume: "Retomar atualizações", paused: "Atualizações pausadas")
        case "nl": return Self(pause: "Updates pauzeren", resume: "Updates hervatten", paused: "Updates gepauzeerd")
        case "ru": return Self(pause: "Приостановить обновления", resume: "Возобновить обновления", paused: "Обновления приостановлены")
        case "ar": return Self(pause: "إيقاف التحديثات مؤقتًا", resume: "استئناف التحديثات", paused: "التحديثات متوقفة مؤقتًا")
        case "ja": return Self(pause: "更新を一時停止", resume: "更新を再開", paused: "更新を一時停止中")
        case "ko": return Self(pause: "업데이트 일시 중지", resume: "업데이트 재개", paused: "업데이트 일시 중지됨")
        case "zh-Hans": return Self(pause: "暂停刷新", resume: "恢复刷新", paused: "已暂停刷新")
        case "hi": return Self(pause: "अपडेट रोकें", resume: "अपडेट फिर शुरू करें", paused: "अपडेट रुके हुए हैं")
        case "tr": return Self(pause: "Güncellemeleri duraklat", resume: "Güncellemeleri sürdür", paused: "Güncellemeler duraklatıldı")
        case "vi": return Self(pause: "Tạm dừng cập nhật", resume: "Tiếp tục cập nhật", paused: "Đã tạm dừng cập nhật")
        case "id": return Self(pause: "Jeda pembaruan", resume: "Lanjutkan pembaruan", paused: "Pembaruan dijeda")
        default: return Self(pause: "Pause updates", resume: "Resume updates", paused: "Updates paused")
        }
    }
}
