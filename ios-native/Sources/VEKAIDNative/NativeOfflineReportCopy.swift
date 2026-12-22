import Foundation

enum NativeOfflineReportCopy {
    enum Key: Int, CaseIterable {
        case title, intro, choose, clearCopy, observation, old, recent
        case importTitle, save, cancel, clearTitle, clearReport, failure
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
            "Rapport Windows", "Rapport importé depuis Fichiers. Il reste sur cet iPhone et ne se connecte pas au PC.", "Choisir un fichier JSON",
            "Effacer la copie locale", "Observation importée", "Ancienne · ne reflète pas l’état actuel",
            "Récente · pas en direct", "Importer cette observation ?", "Enregistrer sur cet iPhone",
            "Annuler", "Effacer la copie sur cet iPhone ?", "Effacer le rapport",
            "Rapport illisible, plus ancien ou indisponible. Aucune donnée enregistrée n’a été modifiée."
        ],
        "en": [
            "Windows report", "Import from Files. This report stays on this iPhone and does not connect to your PC.", "Choose a JSON file",
            "Clear local copy", "Imported observation", "Older · not the current state",
            "Recent · not live", "Import this observation?", "Save on this iPhone",
            "Cancel", "Clear the copy on this iPhone?", "Clear report",
            "Report unreadable, older or unavailable. No saved data was changed."
        ],
        "ar": [
            "تقرير Windows", "استورد التقرير من تطبيق «الملفات». يبقى على هذا الآيفون ولا يتصل بالحاسوب.", "اختيار ملف JSON",
            "حذف النسخة المحلية", "رصد مستورد", "قديم · لا يعكس الحالة الحالية",
            "حديث · ليس مباشرًا", "هل تريد استيراد هذا الرصد؟", "الحفظ على هذا الآيفون",
            "إلغاء", "هل تريد حذف النسخة من هذا الآيفون؟", "حذف التقرير",
            "التقرير غير قابل للقراءة أو أقدم أو غير متاح. لم تتغير أي بيانات محفوظة."
        ],
        "de": [
            "Windows-Bericht", "Importiere den Bericht aus Dateien. Er bleibt auf diesem iPhone und stellt keine Verbindung zum PC her.", "JSON-Datei auswählen",
            "Lokale Kopie löschen", "Importierter Messwert", "Älter · nicht der aktuelle Stand",
            "Aktuell erfasst · nicht live", "Diesen Messwert importieren?", "Auf diesem iPhone speichern",
            "Abbrechen", "Kopie auf diesem iPhone löschen?", "Bericht löschen",
            "Der Bericht ist nicht lesbar, älter oder nicht verfügbar. Gespeicherte Daten blieben unverändert."
        ],
        "es": [
            "Informe de Windows", "Importa el informe desde Archivos. Se queda en este iPhone y no se conecta al PC.", "Elegir un archivo JSON",
            "Borrar copia local", "Registro importado", "Antiguo · no refleja el estado actual",
            "Reciente · no está en directo", "¿Importar este registro?", "Guardar en este iPhone",
            "Cancelar", "¿Borrar la copia de este iPhone?", "Borrar informe",
            "El informe no se puede leer, es anterior o no está disponible. No se modificaron los datos guardados."
        ],
        "hi": [
            "Windows रिपोर्ट", "फ़ाइल्स ऐप से रिपोर्ट आयात करें। यह इसी iPhone पर रहती है और पीसी से नहीं जुड़ती।", "JSON फ़ाइल चुनें",
            "स्थानीय प्रति हटाएँ", "आयातित अवलोकन", "पुराना · वर्तमान स्थिति नहीं",
            "हाल का · लाइव नहीं", "यह अवलोकन आयात करें?", "इस iPhone पर सहेजें",
            "रद्द करें", "इस iPhone से प्रति हटाएँ?", "रिपोर्ट हटाएँ",
            "रिपोर्ट पढ़ी नहीं जा सकी, पुरानी है या उपलब्ध नहीं है। सहेजा गया डेटा नहीं बदला।"
        ],
        "id": [
            "Laporan Windows", "Impor laporan dari File. Laporan tetap di iPhone ini dan tidak terhubung ke PC.", "Pilih berkas JSON",
            "Hapus salinan lokal", "Pengamatan yang diimpor", "Lama · bukan kondisi terkini",
            "Terbaru · bukan pantauan langsung", "Impor pengamatan ini?", "Simpan di iPhone ini",
            "Batal", "Hapus salinan dari iPhone ini?", "Hapus laporan",
            "Laporan tidak dapat dibaca, lebih lama, atau tidak tersedia. Data tersimpan tidak berubah."
        ],
        "it": [
            "Report di Windows", "Importa il report da File. Resta su questo iPhone e non si collega al PC.", "Scegli un file JSON",
            "Elimina copia locale", "Rilevazione importata", "Precedente · non riflette lo stato attuale",
            "Recente · non in tempo reale", "Importare questa rilevazione?", "Salva su questo iPhone",
            "Annulla", "Eliminare la copia da questo iPhone?", "Elimina report",
            "Il report è illeggibile, meno recente o non disponibile. I dati salvati non sono stati modificati."
        ],
        "ja": [
            "Windows レポート", "「ファイル」からレポートを読み込みます。レポートはこの iPhone に保存され、PC には接続しません。", "JSON ファイルを選択",
            "ローカルコピーを削除", "読み込んだ記録", "古い記録 · 現在の状態ではありません",
            "最近の記録 · リアルタイムではありません", "この記録を読み込みますか？", "この iPhone に保存",
            "キャンセル", "この iPhone のコピーを削除しますか？", "レポートを削除",
            "レポートは読み取れないか、古いか、利用できません。保存済みデータは変更されていません。"
        ],
        "ko": [
            "Windows 보고서", "파일 앱에서 보고서를 가져옵니다. 보고서는 이 iPhone에 저장되며 PC에 연결하지 않습니다.", "JSON 파일 선택",
            "로컬 사본 삭제", "가져온 기록", "이전 기록 · 현재 상태가 아님",
            "최근 기록 · 실시간이 아님", "이 기록을 가져올까요?", "이 iPhone에 저장",
            "취소", "이 iPhone의 사본을 삭제할까요?", "보고서 삭제",
            "보고서를 읽을 수 없거나, 더 오래되었거나, 사용할 수 없습니다. 저장된 데이터는 변경되지 않았습니다."
        ],
        "nl": [
            "Windows-rapport", "Importeer het rapport uit Bestanden. Het blijft op deze iPhone en maakt geen verbinding met de pc.", "Kies een JSON-bestand",
            "Lokale kopie wissen", "Geïmporteerde waarneming", "Ouder · niet de huidige status",
            "Recent · niet live", "Deze waarneming importeren?", "Bewaar op deze iPhone",
            "Annuleren", "Kopie op deze iPhone wissen?", "Rapport wissen",
            "Het rapport is onleesbaar, ouder of niet beschikbaar. Opgeslagen gegevens zijn niet gewijzigd."
        ],
        "pt": [
            "Relatório do Windows", "Importe o relatório a partir da app Ficheiros. Fica neste iPhone e não se liga ao PC.", "Escolher um ficheiro JSON",
            "Apagar cópia local", "Observação importada", "Antiga · não reflete o estado atual",
            "Recente · não é em tempo real", "Importar esta observação?", "Guardar neste iPhone",
            "Cancelar", "Apagar a cópia deste iPhone?", "Apagar relatório",
            "O relatório é ilegível, mais antigo ou está indisponível. Os dados guardados não foram alterados."
        ],
        "ru": [
            "Отчёт Windows", "Импортируйте отчёт из приложения «Файлы». Он останется на этом iPhone, без подключения к компьютеру.", "Выбрать файл JSON",
            "Удалить локальную копию", "Импортированное наблюдение", "Старое · не отражает текущее состояние",
            "Недавнее · не в реальном времени", "Импортировать это наблюдение?", "Сохранить на этом iPhone",
            "Отмена", "Удалить копию с этого iPhone?", "Удалить отчёт",
            "Отчёт не читается, устарел или недоступен. Сохранённые данные не изменились."
        ],
        "tr": [
            "Windows raporu", "Raporu Dosyalar’dan içe aktarın. Rapor bu iPhone’da kalır ve bilgisayara bağlanmaz.", "JSON dosyası seç",
            "Yerel kopyayı sil", "İçe aktarılan gözlem", "Eski · güncel durumu yansıtmıyor",
            "Yeni · canlı değil", "Bu gözlem içe aktarılsın mı?", "Bu iPhone’a kaydet",
            "İptal", "Bu iPhone’daki kopya silinsin mi?", "Raporu sil",
            "Rapor okunamıyor, daha eski veya kullanılamıyor. Kayıtlı veriler değişmedi."
        ],
        "vi": [
            "Báo cáo Windows", "Nhập báo cáo từ ứng dụng Tệp. Báo cáo chỉ lưu trên iPhone này và không kết nối với máy tính.", "Chọn tệp JSON",
            "Xóa bản sao cục bộ", "Bản ghi đã nhập", "Cũ · không phản ánh trạng thái hiện tại",
            "Gần đây · không trực tiếp", "Nhập bản ghi này?", "Lưu trên iPhone này",
            "Hủy", "Xóa bản sao trên iPhone này?", "Xóa báo cáo",
            "Không thể đọc báo cáo, báo cáo cũ hơn hoặc không khả dụng. Dữ liệu đã lưu không thay đổi."
        ],
        "zh-Hans": [
            "Windows 报告", "从“文件”导入报告。报告仅保存在这部 iPhone 上，不会连接电脑。", "选择 JSON 文件",
            "删除本地副本", "已导入的记录", "旧记录 · 不代表当前状态",
            "近期记录 · 并非实时", "导入这条记录？", "保存在此 iPhone 上",
            "取消", "删除此 iPhone 上的副本？", "删除报告",
            "报告无法读取、时间较早或不可用。已保存的数据未更改。"
        ],
    ]
}
