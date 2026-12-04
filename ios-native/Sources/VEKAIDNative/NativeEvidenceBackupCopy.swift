import Foundation

enum NativeEvidenceBackupCopy {
    enum Key: Int, CaseIterable {
        case importBackup, exportBackup, warning, rejected, exported, exportFailed, retryImport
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
            "Importer une sauvegarde de preuves", "Exporter mes preuves (JSON)",
            "Le fichier exporté contient tes preuves et références, sans chiffrement. Choisis où le conserver.", "Sauvegarde incompatible. Import annulé.",
            "Sauvegarde exportée.", "Échec de l’export. Le registre local reste intact.",
            "Import non effectué. Sélectionne à nouveau le fichier."
        ],
        "en": [
            "Import an evidence backup", "Export my evidence (JSON)",
            "The exported file contains your evidence and references without encryption. Choose where to keep it.", "Incompatible backup. Nothing was imported.",
            "Backup exported.", "Could not export. The local register was kept.",
            "Nothing was imported. Select the file again."
        ],
        "ar": [
            "استيراد نسخة احتياطية للأدلة", "تصدير أدلتي (JSON)",
            "يحتوي الملف المصدّر على أدلتك ومراجعك دون تشفير. اختر مكان حفظه.", "النسخة غير متوافقة. لم يُستورد شيء.",
            "تم تصدير النسخة الاحتياطية.", "تعذّر التصدير. بقي السجل المحلي دون تغيير.",
            "لم يُستورد شيء. اختر الملف مرة أخرى."
        ],
        "de": [
            "Eine Nachweissicherung importieren", "Meine Nachweise exportieren (JSON)",
            "Die exportierte Datei enthält deine Nachweise und Referenzen unverschlüsselt. Wähle den Speicherort selbst.", "Sicherung nicht kompatibel. Es wurde nichts importiert.",
            "Sicherung exportiert.", "Export fehlgeschlagen. Das lokale Register blieb unverändert.",
            "Nichts wurde importiert. Wähle die Datei erneut aus."
        ],
        "es": [
            "Importar una copia de evidencias", "Exportar mis evidencias (JSON)",
            "El archivo exportado contiene tus evidencias y referencias sin cifrar. Elige dónde guardarlo.", "Copia incompatible. No se importó nada.",
            "Copia exportada.", "Error al exportar. El registro local no cambió.",
            "No se importó nada. Selecciona de nuevo el archivo."
        ],
        "hi": [
            "साक्ष्य का बैकअप आयात करें", "मेरे साक्ष्य निर्यात करें (JSON)",
            "निर्यात की गई फ़ाइल में आपके साक्ष्य और संदर्भ बिना एन्क्रिप्शन के हैं। चुनें कि उसे कहाँ रखना है।", "बैकअप संगत नहीं है। कुछ भी आयात नहीं हुआ।",
            "बैकअप निर्यात हो गया।", "निर्यात नहीं हो सका। स्थानीय रजिस्टर यथावत है।",
            "कुछ भी आयात नहीं हुआ। फ़ाइल फिर से चुनें।"
        ],
        "id": [
            "Impor cadangan bukti", "Ekspor bukti saya (JSON)",
            "Berkas hasil ekspor memuat bukti dan referensi Anda tanpa enkripsi. Pilih lokasi penyimpanannya.", "Cadangan tidak kompatibel. Tidak ada data yang diimpor.",
            "Cadangan diekspor.", "Ekspor gagal. Catatan lokal tidak berubah.",
            "Tidak ada yang diimpor. Pilih kembali berkasnya."
        ],
        "it": [
            "Importa un backup delle evidenze", "Esporta le mie evidenze (JSON)",
            "Il file esportato contiene evidenze e riferimenti senza crittografia. Scegli dove conservarlo.", "Backup incompatibile. Non è stato importato nulla.",
            "Backup esportato.", "Esportazione non riuscita. Il registro locale è rimasto invariato.",
            "Non è stato importato nulla. Seleziona di nuovo il file."
        ],
        "ja": [
            "証拠のバックアップを読み込む", "自分の証拠を書き出す (JSON)",
            "書き出したファイルには証拠と参照情報が暗号化されずに含まれます。保存先を選択してください。", "互換性のないバックアップです。データは読み込まれませんでした。",
            "バックアップを書き出しました。", "書き出せませんでした。端末上の記録は変更されていません。",
            "データは読み込まれませんでした。ファイルを選び直してください。"
        ],
        "ko": [
            "증빙 백업 가져오기", "내 증빙 내보내기 (JSON)",
            "내보낸 파일에는 증빙과 참조 자료가 암호화되지 않은 채 포함됩니다. 저장 위치를 선택하세요.", "백업이 호환되지 않아 아무것도 가져오지 않았습니다.",
            "백업을 내보냈습니다.", "내보낼 수 없습니다. 로컬 기록은 변경되지 않았습니다.",
            "가져온 데이터가 없습니다. 파일을 다시 선택하세요."
        ],
        "nl": [
            "Back-up van bewijs importeren", "Mijn bewijs exporteren (JSON)",
            "Het geëxporteerde bestand bevat je bewijs en verwijzingen zonder versleuteling. Kies waar je het bewaart.", "Back-up is niet compatibel. Er is niets geïmporteerd.",
            "Back-up geëxporteerd.", "Exporteren mislukt. Het lokale register is ongewijzigd.",
            "Er is niets geïmporteerd. Selecteer het bestand opnieuw."
        ],
        "pt": [
            "Importar uma cópia de evidências", "Exportar as minhas evidências (JSON)",
            "O ficheiro exportado contém as tuas evidências e referências sem encriptação. Escolhe onde o guardar.", "Cópia incompatível. Não foram importados dados.",
            "Cópia exportada.", "Falha na exportação. O registo local ficou intacto.",
            "Não foram importados dados. Seleciona o ficheiro novamente."
        ],
        "ru": [
            "Импортировать резервную копию подтверждений", "Экспортировать мои подтверждения (JSON)",
            "В экспортированном файле подтверждения и ссылки хранятся без шифрования. Выберите место хранения.", "Копия несовместима. Данные не импортированы.",
            "Резервная копия экспортирована.", "Не удалось экспортировать файл. Локальный реестр не изменился.",
            "Данные не импортированы. Выберите файл снова."
        ],
        "tr": [
            "Kanıt yedeğini içe aktar", "Kanıtlarımı dışa aktar (JSON)",
            "Dışa aktarılan dosya, kanıtlarını ve referanslarını şifrelenmeden içerir. Nereye kaydedeceğini seç.", "Yedek uyumsuz. Hiçbir veri içe aktarılmadı.",
            "Yedek dışa aktarıldı.", "Dışa aktarma başarısız. Yerel kayıt değişmedi.",
            "Hiçbir veri içe aktarılmadı. Dosyayı yeniden seç."
        ],
        "vi": [
            "Nhập bản sao lưu minh chứng", "Xuất minh chứng của tôi (JSON)",
            "Tệp xuất chứa minh chứng và tài liệu tham chiếu không được mã hóa. Hãy chọn nơi lưu.", "Bản sao lưu không tương thích. Không có dữ liệu nào được nhập.",
            "Đã xuất bản sao lưu.", "Không thể xuất. Sổ ghi cục bộ không thay đổi.",
            "Không có dữ liệu nào được nhập. Hãy chọn lại tệp."
        ],
        "zh-Hans": [
            "导入能力证据备份", "导出我的能力证据 (JSON)",
            "导出的文件包含未加密的证据和参考资料。请选择保存位置。", "备份不兼容。未导入任何数据。",
            "已导出备份。", "无法导出。本机记录未更改。",
            "未导入任何数据。请重新选择文件。"
        ],
    ]
}
