import Foundation

/// A snapshot of local storage and the device's network path, not a sync or service-health claim.
enum NativeLocalContinuity {
    enum Path: Int, Sendable { case checking, connected, offline }
    enum Copy: Int, CaseIterable {
        case title, reviews, deviceNetwork, checking, connected, offline, scope
    }

    static func count(_ read: () throws -> Int) -> NativeTodaySummary.Value {
        do { return .count(try read()) }
        catch { return .unavailable }
    }

    static func text(_ key: Copy, _ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    static func hasCopy(_ locale: String) -> Bool {
        guard let row = labels[locale], row.count == Copy.allCases.count else { return false }
        return row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": ["Données et réseau", "Révisions Academy", "Réseau de l’appareil", "Vérification…", "Connexion détectée", "Hors ligne", "Données sur cet appareil. La connexion détectée ne confirme ni l’accès à un service ni la synchronisation."],
        "en": ["Data and network", "Academy reviews", "Device network", "Checking…", "Connection detected", "Offline", "Data on this device. A detected connection does not confirm service access or synchronization."],
        "ar": ["البيانات والشبكة", "مراجعات الأكاديمية", "شبكة الجهاز", "جارٍ التحقق…", "تم رصد اتصال", "دون اتصال", "البيانات على هذا الجهاز. رصد اتصال لا يؤكد الوصول إلى أي خدمة أو اكتمال المزامنة."],
        "de": ["Daten und Netzwerk", "Academy-Wiederholungen", "Gerätenetzwerk", "Prüfung läuft…", "Verbindung erkannt", "Offline", "Daten auf diesem Gerät. Eine erkannte Verbindung bestätigt weder den Dienstzugriff noch die Synchronisierung."],
        "es": ["Datos y red", "Repasos de la Academia", "Red del dispositivo", "Comprobando…", "Conexión detectada", "Sin conexión", "Datos de este dispositivo. Detectar una conexión no confirma el acceso a un servicio ni la sincronización."],
        "hi": ["डेटा और नेटवर्क", "Academy की पुनरावृत्तियाँ", "डिवाइस का नेटवर्क", "जाँच हो रही है…", "कनेक्शन मिला", "ऑफ़लाइन", "डेटा इस डिवाइस पर है। कनेक्शन मिलने से किसी सेवा तक पहुँच या सिंक होने की पुष्टि नहीं होती।"],
        "id": ["Data dan jaringan", "Ulasan Academy", "Jaringan perangkat", "Memeriksa…", "Koneksi terdeteksi", "Luring", "Data di perangkat ini. Terdeteksinya koneksi tidak mengonfirmasi akses ke layanan atau sinkronisasi."],
        "it": ["Dati e rete", "Ripassi Academy", "Rete del dispositivo", "Verifica in corso…", "Connessione rilevata", "Offline", "Dati su questo dispositivo. Una connessione rilevata non conferma l’accesso a un servizio né la sincronizzazione."],
        "ja": ["データとネットワーク", "アカデミーの復習記録", "端末のネットワーク", "確認中…", "接続を検出", "オフライン", "この端末上のデータです。接続を検出しても、サービスへのアクセスや同期は確認できません。"],
        "ko": ["데이터 및 네트워크", "아카데미 복습 기록", "기기 네트워크", "확인 중…", "연결 감지됨", "오프라인", "이 기기의 데이터입니다. 연결이 감지되어도 서비스 접근이나 동기화가 확인된 것은 아닙니다."],
        "nl": ["Gegevens en netwerk", "Herhalingen in Academy", "Netwerk van dit apparaat", "Controleren…", "Verbinding gedetecteerd", "Offline", "Gegevens op dit apparaat. Een gedetecteerde verbinding bevestigt geen toegang tot een dienst of synchronisatie."],
        "pt": ["Dados e rede", "Revisões da Academia", "Rede do dispositivo", "A verificar…", "Ligação detetada", "Sem ligação", "Dados neste dispositivo. Detetar uma ligação não confirma o acesso a um serviço nem a sincronização."],
        "ru": ["Данные и сеть", "Повторения в Академии", "Сеть устройства", "Проверка…", "Подключение обнаружено", "Офлайн", "Данные на этом устройстве. Обнаружение подключения не подтверждает доступ к сервису или синхронизацию."],
        "tr": ["Veriler ve ağ", "Akademi tekrarları", "Cihaz ağı", "Kontrol ediliyor…", "Bağlantı algılandı", "Çevrimdışı", "Veriler bu cihazda. Bağlantının algılanması bir hizmete erişimi veya eşzamanlamayı doğrulamaz."],
        "vi": ["Dữ liệu và mạng", "Lượt ôn tập Học viện", "Mạng của thiết bị", "Đang kiểm tra…", "Đã phát hiện kết nối", "Ngoại tuyến", "Dữ liệu nằm trên thiết bị này. Phát hiện kết nối không xác nhận truy cập dịch vụ hoặc đồng bộ."],
        "zh-Hans": ["数据与网络", "学院复习记录", "设备网络", "正在检查…", "检测到连接", "离线", "数据保存在此设备上。检测到连接并不代表服务可用或已完成同步。"]
    ]
}
