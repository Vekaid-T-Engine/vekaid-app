/// Native-file actions for the Release & Discover checklist, separate from Web import.
enum NativeReleaseBackupCopy {
    enum Key: Int, CaseIterable { case importFile, export, exported, exportFailed }

    static var supportedLocales: Set<String> { Set(labels.keys) }

    static func text(_ key: Key, _ language: NativeShellLocale) -> String {
        (labels[language.identifier] ?? labels["en"]!)[key.rawValue]
    }

    private static let labels: [String: [String]] = [
        "fr": ["Importer une sauvegarde VEKAID", "Exporter une sauvegarde VEKAID", "Sauvegarde exportée. La checklist locale reste inchangée.", "Échec de l’export. La checklist locale reste inchangée."],
        "en": ["Import a VEKAID backup", "Export a VEKAID backup", "Backup exported. The local checklist is unchanged.", "Export failed. The local checklist is unchanged."],
        "ar": ["استيراد نسخة VEKAID الاحتياطية", "تصدير نسخة VEKAID الاحتياطية", "تم تصدير النسخة الاحتياطية. لم تتغيّر قائمة التحقق المحلية.", "تعذّر التصدير. لم تتغيّر قائمة التحقق المحلية."],
        "de": ["VEKAID-Sicherung importieren", "VEKAID-Sicherung exportieren", "Sicherung exportiert. Die lokale Checkliste bleibt unverändert.", "Export fehlgeschlagen. Die lokale Checkliste bleibt unverändert."],
        "es": ["Importar copia de seguridad de VEKAID", "Exportar copia de seguridad de VEKAID", "Se exportó la copia de seguridad. La lista local no ha cambiado.", "No se pudo exportar. La lista local no ha cambiado."],
        "hi": ["VEKAID बैकअप इंपोर्ट करें", "VEKAID बैकअप एक्सपोर्ट करें", "बैकअप एक्सपोर्ट हुआ। स्थानीय चेकलिस्ट नहीं बदली।", "एक्सपोर्ट नहीं हो सका। स्थानीय चेकलिस्ट नहीं बदली।"],
        "id": ["Impor cadangan VEKAID", "Ekspor cadangan VEKAID", "Cadangan diekspor. Daftar periksa lokal tidak berubah.", "Ekspor gagal. Daftar periksa lokal tidak berubah."],
        "it": ["Importa un backup VEKAID", "Esporta un backup VEKAID", "Backup esportato. La checklist locale non è cambiata.", "Esportazione non riuscita. La checklist locale non è cambiata."],
        "ja": ["VEKAID のバックアップを読み込む", "VEKAID のバックアップを書き出す", "バックアップを書き出しました。端末内のチェックリストは変更されていません。", "書き出せませんでした。端末内のチェックリストは変更されていません。"],
        "ko": ["VEKAID 백업 가져오기", "VEKAID 백업 내보내기", "백업을 내보냈습니다. 로컬 체크리스트는 변경되지 않았습니다.", "내보내지 못했습니다. 로컬 체크리스트는 변경되지 않았습니다."],
        "nl": ["VEKAID-back-up importeren", "VEKAID-back-up exporteren", "Back-up geëxporteerd. De lokale checklist is ongewijzigd.", "Export mislukt. De lokale checklist is ongewijzigd."],
        "pt": ["Importar uma cópia de segurança VEKAID", "Exportar uma cópia de segurança VEKAID", "Cópia de segurança exportada. A lista local não foi alterada.", "Falha na exportação. A lista local não foi alterada."],
        "ru": ["Импортировать резервную копию VEKAID", "Экспортировать резервную копию VEKAID", "Резервная копия экспортирована. Локальный список проверок не изменён.", "Не удалось экспортировать копию. Локальный список проверок не изменён."],
        "tr": ["VEKAID yedeğini içe aktar", "VEKAID yedeğini dışa aktar", "Yedek dışa aktarıldı. Yerel kontrol listesi değişmedi.", "Dışa aktarma başarısız oldu. Yerel kontrol listesi değişmedi."],
        "vi": ["Nhập bản sao lưu VEKAID", "Xuất bản sao lưu VEKAID", "Đã xuất bản sao lưu. Danh sách kiểm tra cục bộ không thay đổi.", "Không thể xuất. Danh sách kiểm tra cục bộ không thay đổi."],
        "zh-Hans": ["导入 VEKAID 备份", "导出 VEKAID 备份", "备份已导出，本机检查清单未更改。", "导出失败，本机检查清单未更改。"],
    ]
}
