enum AcademyNativeBackupCopy {
    enum Key: Int, CaseIterable {
        case title, export, instructions, exported, exportFailed, restored, certificationAdditions, certificationKept
    }

    static func text(_ key: Key, locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    static func complete(_ locale: String) -> Bool {
        guard let row = labels[locale] else { return false }
        return row.count == Key.allCases.count && row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": ["Sauvegarde Academy", "Exporter la progression", "Importe une sauvegarde Academy ou la sauvegarde Web v23. Les données existantes ne sont pas remplacées. Le fichier JSON exporté n’est pas chiffré.", "Progression exportée", "Impossible d’exporter la progression. Les données locales sont intactes.", "Sauvegarde importée. Les données existantes ont été conservées.", "Certifications à ajouter", "Certifications conservées"],
        "en": ["Academy backup", "Export progress", "Import an Academy backup or the Web v23 backup. Existing data is not replaced. The exported JSON file is not encrypted.", "Progress exported", "Could not export progress. Local data was not changed.", "Backup imported. Existing data was kept.", "Certifications to add", "Certifications kept"],
        "ar": ["نسخة الأكاديمية الاحتياطية", "تصدير التقدم", "استورد نسخة الأكاديمية الاحتياطية أو نسخة الويب v23. لا تُستبدل البيانات الموجودة. ملف JSON المصدّر غير مشفر.", "تم تصدير التقدم", "تعذر تصدير التقدم. لم تتغير البيانات المحلية.", "تم استيراد النسخة الاحتياطية. تم الاحتفاظ بالبيانات الموجودة.", "الشهادات التي ستُضاف", "الشهادات المحفوظة"],
        "de": ["Academy-Sicherung", "Fortschritt exportieren", "Importiere eine Academy-Sicherung oder die Web-v23-Sicherung. Vorhandene Daten werden nicht ersetzt. Die exportierte JSON-Datei ist nicht verschlüsselt.", "Fortschritt exportiert", "Der Fortschritt konnte nicht exportiert werden. Lokale Daten blieben unverändert.", "Sicherung importiert. Vorhandene Daten wurden beibehalten.", "Hinzuzufügende Zertifizierungen", "Beibehaltene Zertifizierungen"],
        "es": ["Copia de seguridad de Academy", "Exportar progreso", "Importa una copia de Academy o de la Web v23. No se reemplazan los datos existentes. El archivo JSON exportado no está cifrado.", "Progreso exportado", "No se pudo exportar el progreso. Los datos locales no cambiaron.", "Copia importada. Se conservaron los datos existentes.", "Certificaciones que se añadirán", "Certificaciones conservadas"],
        "hi": ["Academy बैकअप", "प्रगति निर्यात करें", "Academy बैकअप या वेब v23 बैकअप आयात करें। मौजूदा डेटा नहीं बदला जाता। निर्यात की गई JSON फ़ाइल एन्क्रिप्टेड नहीं है।", "प्रगति निर्यात की गई", "प्रगति निर्यात नहीं हो सकी। स्थानीय डेटा नहीं बदला।", "बैकअप आयात किया गया। मौजूदा डेटा सुरक्षित है।", "जोड़े जाने वाले प्रमाणन", "सुरक्षित प्रमाणन"],
        "id": ["Cadangan Academy", "Ekspor progres", "Impor cadangan Academy atau Web v23. Data yang ada tidak diganti. Berkas JSON hasil ekspor tidak dienkripsi.", "Progres berhasil diekspor", "Progres tidak dapat diekspor. Data lokal tidak berubah.", "Cadangan diimpor. Data yang ada dipertahankan.", "Sertifikasi yang akan ditambahkan", "Sertifikasi yang dipertahankan"],
        "it": ["Backup di Academy", "Esporta i progressi", "Importa un backup di Academy o del Web v23. I dati esistenti non vengono sostituiti. Il file JSON esportato non è crittografato.", "Progressi esportati", "Impossibile esportare i progressi. I dati locali sono rimasti intatti.", "Backup importato. I dati esistenti sono stati conservati.", "Certificazioni da aggiungere", "Certificazioni conservate"],
        "ja": ["アカデミーのバックアップ", "進捗を書き出す", "アカデミーまたは Web v23 のバックアップを読み込みます。既存のデータは置き換えられません。出力される JSON ファイルは暗号化されません。", "進捗を書き出しました", "進捗を書き出せませんでした。端末内のデータは変更されていません。", "バックアップを読み込みました。既存のデータは保持されています。", "追加する認定資格", "保持する認定資格"],
        "ko": ["아카데미 백업", "진행 상황 내보내기", "아카데미 또는 웹 v23 백업을 가져옵니다. 기존 데이터는 대체하지 않습니다. 내보낸 JSON 파일은 암호화되지 않습니다.", "진행 상황을 내보냈습니다", "진행 상황을 내보낼 수 없습니다. 로컬 데이터는 변경되지 않았습니다.", "백업을 가져왔습니다. 기존 데이터는 유지되었습니다.", "추가할 자격증", "유지할 자격증"],
        "nl": ["Academy-back-up", "Voortgang exporteren", "Importeer een Academy-back-up of de Web v23-back-up. Bestaande gegevens worden niet vervangen. Het geëxporteerde JSON-bestand is niet versleuteld.", "Voortgang geëxporteerd", "Voortgang kon niet worden geëxporteerd. Lokale gegevens zijn niet gewijzigd.", "Back-up geïmporteerd. Bestaande gegevens zijn behouden.", "Toe te voegen certificeringen", "Behouden certificeringen"],
        "pt": ["Cópia de segurança da Academy", "Exportar progresso", "Importe uma cópia da Academy ou da Web v23. Os dados existentes não são substituídos. O ficheiro JSON exportado não é encriptado.", "Progresso exportado", "Não foi possível exportar. Os dados locais não foram alterados.", "Cópia importada. Os dados existentes foram mantidos.", "Certificações a adicionar", "Certificações mantidas"],
        "ru": ["Резервная копия Академии", "Экспортировать прогресс", "Импортируйте копию Академии или Web v23. Существующие данные не заменяются. Экспортированный файл JSON не зашифрован.", "Прогресс экспортирован", "Не удалось экспортировать прогресс. Локальные данные не изменились.", "Копия импортирована. Существующие данные сохранены.", "Сертификации для добавления", "Сохранённые сертификации"],
        "tr": ["Akademi yedeği", "İlerlemeyi dışa aktar", "Akademi yedeğini veya Web v23 yedeğini içe aktar. Mevcut veriler değiştirilmez. Dışa aktarılan JSON dosyası şifrelenmez.", "İlerleme dışa aktarıldı", "İlerleme dışa aktarılamadı. Yerel veriler değiştirilmedi.", "Yedek içe aktarıldı. Mevcut veriler korundu.", "Eklenecek sertifikalar", "Korunan sertifikalar"],
        "vi": ["Bản sao lưu Học viện", "Xuất tiến độ", "Nhập bản sao lưu Học viện hoặc Web v23. Dữ liệu hiện có không bị thay thế. Tệp JSON được xuất không mã hóa.", "Đã xuất tiến độ", "Không thể xuất tiến độ. Dữ liệu cục bộ không thay đổi.", "Đã nhập bản sao lưu. Dữ liệu hiện có được giữ lại.", "Chứng chỉ sẽ thêm", "Chứng chỉ được giữ lại"],
        "zh-Hans": ["学院备份", "导出学习进度", "导入学院备份或网页 v23 备份。仅添加本机没有的记录，不覆盖现有数据。导出的 JSON 文件未加密。", "学习进度已导出", "无法导出学习进度。本机数据未更改。", "已导入备份。现有数据已保留。", "将添加的认证", "保留的认证"],
    ]
}
