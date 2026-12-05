import Foundation

enum NativeGitHubSnapshotCopy {
    enum Key: Int, CaseIterable {
        case publicRepo, importJSON, localOnly, rejected, localSnapshot, date, empty, noResults, close, search
    }

    static func text(_ key: Key, _ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = labels[locale] else { return false }
        return row.count == Key.allCases.count && row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": [
            "Dépôt public VEKAID", "Importer un instantané JSON",
            "Les instantanés importés restent locaux. La connexion GitHub ne les synchronise pas.", "Instantané refusé. Les données déjà ouvertes sont conservées.",
            "Instantané local · non synchronisé", "Date de l’observation",
            "Aucune pull request dans ce fichier.", "Aucun résultat.",
            "Fermer l’instantané", "Rechercher une pull request"
        ],
        "en": [
            "VEKAID public repository", "Import a JSON snapshot",
            "Imported snapshots stay local. Signing in to GitHub does not sync them.", "Snapshot rejected. Previously opened data was kept.",
            "Local snapshot · not synced", "Observation date",
            "No pull requests in this file.", "No results.",
            "Close snapshot", "Find a pull request"
        ],
        "ar": [
            "مستودع VEKAID العام", "استيراد لقطة JSON",
            "تبقى اللقطات المستوردة محلية. تسجيل الدخول إلى GitHub لا يزامنها.", "رُفضت اللقطة. تم الاحتفاظ بالبيانات المفتوحة سابقًا.",
            "لقطة محلية · غير متزامنة", "تاريخ الرصد",
            "لا توجد طلبات سحب في هذا الملف.", "لا توجد نتائج.",
            "إغلاق اللقطة", "البحث عن طلب سحب"
        ],
        "de": [
            "Öffentliches VEKAID-Repository", "JSON-Schnappschuss importieren",
            "Importierte Schnappschüsse bleiben lokal. Die GitHub-Anmeldung synchronisiert sie nicht.", "Schnappschuss abgelehnt. Bereits geöffnete Daten wurden beibehalten.",
            "Lokaler Schnappschuss · nicht synchronisiert", "Datum der Erfassung",
            "Keine Pull Requests in dieser Datei.", "Keine Ergebnisse.",
            "Schnappschuss schließen", "Pull Request suchen"
        ],
        "es": [
            "Repositorio público de VEKAID", "Importar una instantánea JSON",
            "Las instantáneas importadas se guardan en este dispositivo. Iniciar sesión en GitHub no las sincroniza.", "Instantánea rechazada. Se conservaron los datos ya abiertos.",
            "Instantánea local · sin sincronizar", "Fecha de observación",
            "No hay solicitudes de incorporación en este archivo.", "Sin resultados.",
            "Cerrar instantánea", "Buscar una solicitud de incorporación"
        ],
        "hi": [
            "VEKAID का सार्वजनिक रिपॉज़िटरी", "JSON स्नैपशॉट आयात करें",
            "आयातित स्नैपशॉट इस डिवाइस पर रहते हैं। GitHub में साइन इन करने से वे सिंक नहीं होते।", "स्नैपशॉट अस्वीकार हुआ। पहले से खोला गया डेटा सुरक्षित है।",
            "स्थानीय स्नैपशॉट · सिंक नहीं हुआ", "अवलोकन की तारीख",
            "इस फ़ाइल में कोई पुल रिक्वेस्ट नहीं है।", "कोई नतीजा नहीं।",
            "स्नैपशॉट बंद करें", "पुल रिक्वेस्ट खोजें"
        ],
        "id": [
            "Repositori publik VEKAID", "Impor rekaman JSON",
            "Rekaman yang diimpor tetap di perangkat ini. Masuk ke GitHub tidak menyinkronkannya.", "Rekaman ditolak. Data yang sudah dibuka tetap dipertahankan.",
            "Rekaman lokal · tidak disinkronkan", "Tanggal pengamatan",
            "Tidak ada pull request di berkas ini.", "Tidak ada hasil.",
            "Tutup rekaman", "Cari pull request"
        ],
        "it": [
            "Repository pubblico di VEKAID", "Importa un’istantanea JSON",
            "Le istantanee importate restano sul dispositivo. Accedere a GitHub non le sincronizza.", "Istantanea rifiutata. I dati già aperti sono stati conservati.",
            "Istantanea locale · non sincronizzata", "Data della rilevazione",
            "Nessuna pull request in questo file.", "Nessun risultato.",
            "Chiudi istantanea", "Cerca una pull request"
        ],
        "ja": [
            "VEKAID の公開リポジトリ", "JSON スナップショットを読み込む",
            "読み込んだスナップショットはこの端末に保存されます。GitHub にログインしても同期されません。", "スナップショットを読み込めませんでした。すでに開いていたデータは保持されています。",
            "ローカルスナップショット · 未同期", "記録日",
            "このファイルにプルリクエストはありません。", "結果はありません。",
            "スナップショットを閉じる", "プルリクエストを検索"
        ],
        "ko": [
            "VEKAID 공개 저장소", "JSON 스냅샷 가져오기",
            "가져온 스냅샷은 이 기기에만 저장됩니다. GitHub에 로그인해도 동기화되지 않습니다.", "스냅샷을 가져올 수 없습니다. 기존에 열었던 데이터는 유지됩니다.",
            "로컬 스냅샷 · 동기화되지 않음", "기록 날짜",
            "이 파일에 풀 리퀘스트가 없습니다.", "검색 결과가 없습니다.",
            "스냅샷 닫기", "풀 리퀘스트 찾기"
        ],
        "nl": [
            "Openbare VEKAID-repository", "JSON-momentopname importeren",
            "Geïmporteerde momentopnamen blijven op dit apparaat. Inloggen bij GitHub synchroniseert ze niet.", "Momentopname geweigerd. Eerder geopende gegevens zijn behouden.",
            "Lokale momentopname · niet gesynchroniseerd", "Datum van waarneming",
            "Dit bestand bevat geen pull requests.", "Geen resultaten.",
            "Momentopname sluiten", "Pull request zoeken"
        ],
        "pt": [
            "Repositório público do VEKAID", "Importar um registo JSON",
            "Os registos importados ficam neste dispositivo. Iniciar sessão no GitHub não os sincroniza.", "Registo rejeitado. Os dados já abertos foram mantidos.",
            "Registo local · não sincronizado", "Data da observação",
            "Não há pull requests neste ficheiro.", "Sem resultados.",
            "Fechar registo", "Procurar uma pull request"
        ],
        "ru": [
            "Публичный репозиторий VEKAID", "Импортировать снимок JSON",
            "Импортированные снимки остаются на устройстве. Вход в GitHub не синхронизирует их.", "Снимок отклонён. Ранее открытые данные сохранены.",
            "Локальный снимок · без синхронизации", "Дата наблюдения",
            "В этом файле нет запросов на слияние.", "Ничего не найдено.",
            "Закрыть снимок", "Найти запрос на слияние"
        ],
        "tr": [
            "VEKAID herkese açık deposu", "JSON anlık görüntüsü içe aktar",
            "İçe aktarılan anlık görüntüler bu aygıtta kalır. GitHub’da oturum açmak bunları eşzamanlamaz.", "Anlık görüntü reddedildi. Önceden açılan veriler korundu.",
            "Yerel anlık görüntü · eşzamanlanmadı", "Gözlem tarihi",
            "Bu dosyada çekme isteği yok.", "Sonuç yok.",
            "Anlık görüntüyü kapat", "Çekme isteği ara"
        ],
        "vi": [
            "Kho mã công khai của VEKAID", "Nhập bản chụp JSON",
            "Bản chụp đã nhập chỉ lưu trên thiết bị này. Đăng nhập GitHub không đồng bộ chúng.", "Bản chụp bị từ chối. Dữ liệu đã mở vẫn được giữ nguyên.",
            "Bản chụp cục bộ · chưa đồng bộ", "Ngày ghi nhận",
            "Tệp này không có yêu cầu kéo.", "Không có kết quả.",
            "Đóng bản chụp", "Tìm yêu cầu kéo"
        ],
        "zh-Hans": [
            "VEKAID 公开仓库", "导入 JSON 快照",
            "导入的快照仅保存在本机。登录 GitHub 不会同步这些快照。", "快照被拒绝。已打开的数据保持不变。",
            "本地快照 · 未同步", "记录日期",
            "此文件中没有拉取请求。", "没有结果。",
            "关闭快照", "搜索拉取请求"
        ],
    ]
}
