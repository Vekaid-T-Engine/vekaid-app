/// Presentation labels; the stored Web skill names and evidence types remain unchanged.
enum NativeSkillEvidenceCopy {
    enum Key: Int, CaseIterable {
        case title, introduction, toDocument, evidence, storageUnavailable, documentOutcome
        case type, proofPrompt, referencePrompt, save, history, noEvidence, saved, saveFailure
        case security, networking, lab, pullRequest, test, project, explanation
    }

    static var supportedLocales: Set<String> { Set(labels.keys) }

    static func text(_ key: Key, _ language: NativeShellLocale) -> String {
        (labels[language.identifier] ?? labels["en"]!)[key.rawValue]
    }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = labels[locale] else { return false }
        return row.count == Key.allCases.count && row.allSatisfy { !$0.isEmpty }
    }

    static func skillTitle(_ skill: NativeSkill, _ language: NativeShellLocale) -> String {
        switch skill {
        case .security: return text(.security, language)
        case .networks: return text(.networking, language)
        default: return skill.rawValue
        }
    }

    static func kindTitle(_ kind: NativeEvidenceKind, _ language: NativeShellLocale) -> String {
        switch kind {
        case .lab: return text(.lab, language)
        case .pullRequest: return text(.pullRequest, language)
        case .test: return text(.test, language)
        case .project: return text(.project, language)
        case .explanation: return text(.explanation, language)
        }
    }

    private static let labels: [String: [String]] = [
        "fr": [
            "Preuves de compétences", "Les preuves décrivent des résultats observables, pas un niveau ni une certification.", "À documenter",
            "Preuves", "Registre local indisponible. Aucune donnée modifiée.", "Documenter un résultat",
            "Type", "Ce que la preuve démontre", "Référence (facultative)",
            "Enregistrer la preuve", "Historique", "Aucune preuve enregistrée.",
            "Preuve enregistrée sur cet appareil.", "Impossible d’enregistrer la preuve.", "Sécurité",
            "Réseaux", "Lab reproductible", "Git / PR",
            "Test", "Projet", "Explication technique"
        ],
        "en": [
            "Skills evidence", "Evidence describes observable results, not a score or certification.", "Not documented yet",
            "Evidence", "Local evidence is unavailable. No data was changed.", "Document an outcome",
            "Type", "What the evidence shows", "Reference (optional)",
            "Save evidence", "History", "No evidence recorded.",
            "Evidence saved on this device.", "Could not save evidence.", "Security",
            "Networking", "Reproducible lab", "Git / PR",
            "Test", "Project", "Technical explanation"
        ],
        "ar": [
            "أدلة المهارات", "تصف الأدلة نتائج يمكن ملاحظتها، ولا تمثّل مستوى أو شهادة.", "لم تُوثّق بعد",
            "الأدلة", "سجل الأدلة المحلي غير متاح. لم تتغيّر أي بيانات.", "توثيق نتيجة",
            "النوع", "ما الذي يوضّحه الدليل؟", "المرجع (اختياري)",
            "حفظ الدليل", "السجل", "لا توجد أدلة مسجّلة.",
            "تم حفظ الدليل على هذا الجهاز.", "تعذّر حفظ الدليل.", "الأمان",
            "الشبكات", "مختبر قابل لإعادة التنفيذ", "Git / PR",
            "اختبار", "مشروع", "شرح تقني"
        ],
        "de": [
            "Kompetenznachweise", "Nachweise beschreiben beobachtbare Ergebnisse, keine Bewertung oder Zertifizierung.", "Noch nicht dokumentiert",
            "Nachweise", "Das lokale Nachweisregister ist nicht verfügbar. Es wurden keine Daten geändert.", "Ein Ergebnis dokumentieren",
            "Typ", "Was der Nachweis zeigt", "Referenz (optional)",
            "Nachweis speichern", "Verlauf", "Keine Nachweise erfasst.",
            "Nachweis auf diesem Gerät gespeichert.", "Der Nachweis konnte nicht gespeichert werden.", "Sicherheit",
            "Netzwerke", "Reproduzierbares Labor", "Git / PR",
            "Test", "Projekt", "Technische Erläuterung"
        ],
        "es": [
            "Evidencias de competencias", "Las evidencias describen resultados observables, no un nivel ni una certificación.", "Por documentar",
            "Evidencias", "El registro local no está disponible. No se modificaron los datos.", "Documentar un resultado",
            "Tipo", "Qué demuestra la evidencia", "Referencia (opcional)",
            "Guardar evidencia", "Historial", "No hay evidencias registradas.",
            "Evidencia guardada en este dispositivo.", "No se pudo guardar la evidencia.", "Seguridad",
            "Redes", "Laboratorio reproducible", "Git / PR",
            "Prueba", "Proyecto", "Explicación técnica"
        ],
        "hi": [
            "कौशल के प्रमाण", "प्रमाण ऐसे परिणाम बताते हैं जिन्हें देखा जा सकता है, न कि कोई स्तर या प्रमाणपत्र।", "अभी दर्ज नहीं किया गया",
            "प्रमाण", "स्थानीय प्रमाण रजिस्टर उपलब्ध नहीं है। कोई डेटा नहीं बदला गया।", "परिणाम दर्ज करें",
            "प्रकार", "प्रमाण क्या दिखाता है", "संदर्भ (वैकल्पिक)",
            "प्रमाण सहेजें", "इतिहास", "कोई प्रमाण दर्ज नहीं है।",
            "प्रमाण इस डिवाइस पर सहेजा गया।", "प्रमाण सहेजा नहीं जा सका।", "सुरक्षा",
            "नेटवर्किंग", "दोहराया जा सकने वाला अभ्यास", "Git / PR",
            "परीक्षण", "प्रोजेक्ट", "तकनीकी व्याख्या"
        ],
        "id": [
            "Bukti keterampilan", "Bukti menjelaskan hasil yang dapat diamati, bukan tingkat kemampuan atau sertifikasi.", "Belum didokumentasikan",
            "Bukti", "Daftar bukti lokal tidak tersedia. Tidak ada data yang diubah.", "Dokumentasikan hasil",
            "Jenis", "Apa yang ditunjukkan bukti", "Referensi (opsional)",
            "Simpan bukti", "Riwayat", "Belum ada bukti yang tercatat.",
            "Bukti disimpan di perangkat ini.", "Bukti tidak dapat disimpan.", "Keamanan",
            "Jaringan", "Lab yang dapat diulang", "Git / PR",
            "Pengujian", "Proyek", "Penjelasan teknis"
        ],
        "it": [
            "Prove delle competenze", "Le prove descrivono risultati osservabili, non un livello o una certificazione.", "Da documentare",
            "Prove", "Il registro locale non è disponibile. Nessun dato è stato modificato.", "Documenta un risultato",
            "Tipo", "Che cosa dimostra la prova", "Riferimento (facoltativo)",
            "Salva la prova", "Cronologia", "Nessuna prova registrata.",
            "Prova salvata su questo dispositivo.", "Impossibile salvare la prova.", "Sicurezza",
            "Reti", "Laboratorio riproducibile", "Git / PR",
            "Test", "Progetto", "Spiegazione tecnica"
        ],
        "ja": [
            "スキルの証跡", "証跡は確認できる成果を記録するもので、レベルや認定を示すものではありません。", "未記録",
            "証跡", "ローカルの証跡台帳を利用できません。データは変更されていません。", "成果を記録",
            "種類", "証跡から確認できること", "参考情報（任意）",
            "証跡を保存", "履歴", "証跡は記録されていません。",
            "この端末に証跡を保存しました。", "証跡を保存できませんでした。", "セキュリティ",
            "ネットワーク", "再現可能な実習", "Git / PR",
            "テスト", "プロジェクト", "技術解説"
        ],
        "ko": [
            "역량 증빙", "증빙은 관찰할 수 있는 결과를 설명하며, 수준이나 자격증을 나타내지 않습니다.", "아직 기록되지 않음",
            "증빙", "로컬 증빙 기록을 사용할 수 없습니다. 데이터는 변경되지 않았습니다.", "결과 기록",
            "유형", "증빙으로 확인할 수 있는 내용", "참조(선택 사항)",
            "증빙 저장", "기록", "저장된 증빙이 없습니다.",
            "이 기기에 증빙을 저장했습니다.", "증빙을 저장하지 못했습니다.", "보안",
            "네트워크", "재현 가능한 실습", "Git / PR",
            "테스트", "프로젝트", "기술 설명"
        ],
        "nl": [
            "Bewijs van vaardigheden", "Bewijs beschrijft waarneembare resultaten, geen niveau of certificering.", "Nog niet gedocumenteerd",
            "Bewijs", "Het lokale bewijsregister is niet beschikbaar. Er zijn geen gegevens gewijzigd.", "Een resultaat documenteren",
            "Type", "Wat het bewijs aantoont", "Referentie (optioneel)",
            "Bewijs opslaan", "Geschiedenis", "Geen bewijs vastgelegd.",
            "Bewijs opgeslagen op dit apparaat.", "Bewijs kon niet worden opgeslagen.", "Beveiliging",
            "Netwerken", "Reproduceerbaar practicum", "Git / PR",
            "Test", "Project", "Technische toelichting"
        ],
        "pt": [
            "Evidências de competências", "As evidências descrevem resultados observáveis, não um nível nem uma certificação.", "Por documentar",
            "Evidências", "O registo local não está disponível. Nenhum dado foi alterado.", "Documentar um resultado",
            "Tipo", "O que a evidência demonstra", "Referência (opcional)",
            "Guardar evidência", "Histórico", "Nenhuma evidência registada.",
            "Evidência guardada neste dispositivo.", "Não foi possível guardar a evidência.", "Segurança",
            "Redes", "Laboratório reproduzível", "Git / PR",
            "Teste", "Projeto", "Explicação técnica"
        ],
        "ru": [
            "Подтверждения навыков", "Записи подтверждают наблюдаемые результаты, а не уровень навыка или сертификацию.", "Пока не задокументировано",
            "Подтверждения", "Локальный журнал недоступен. Данные не изменены.", "Задокументировать результат",
            "Тип", "Что подтверждает запись", "Ссылка или источник (необязательно)",
            "Сохранить подтверждение", "История", "Нет сохранённых подтверждений.",
            "Подтверждение сохранено на этом устройстве.", "Не удалось сохранить подтверждение.", "Безопасность",
            "Сети", "Воспроизводимая лабораторная работа", "Git / PR",
            "Тест", "Проект", "Техническое объяснение"
        ],
        "tr": [
            "Beceri kanıtları", "Kanıtlar bir seviyeyi veya sertifikayı değil, gözlemlenebilir sonuçları açıklar.", "Henüz belgelenmedi",
            "Kanıtlar", "Yerel kanıt kaydı kullanılamıyor. Hiçbir veri değiştirilmedi.", "Bir sonucu belgele",
            "Tür", "Kanıtın gösterdiği sonuç", "Referans (isteğe bağlı)",
            "Kanıtı kaydet", "Geçmiş", "Kaydedilmiş kanıt yok.",
            "Kanıt bu aygıta kaydedildi.", "Kanıt kaydedilemedi.", "Güvenlik",
            "Ağlar", "Tekrarlanabilir laboratuvar çalışması", "Git / PR",
            "Test", "Proje", "Teknik açıklama"
        ],
        "vi": [
            "Minh chứng kỹ năng", "Minh chứng mô tả kết quả có thể quan sát, không phải trình độ hay chứng chỉ.", "Chưa ghi nhận",
            "Minh chứng", "Không thể mở sổ minh chứng cục bộ. Không có dữ liệu nào bị thay đổi.", "Ghi nhận một kết quả",
            "Loại", "Minh chứng cho thấy điều gì", "Tham chiếu (không bắt buộc)",
            "Lưu minh chứng", "Lịch sử", "Chưa có minh chứng nào được ghi nhận.",
            "Đã lưu minh chứng trên thiết bị này.", "Không thể lưu minh chứng.", "Bảo mật",
            "Mạng máy tính", "Bài thực hành có thể tái lập", "Git / PR",
            "Kiểm thử", "Dự án", "Giải thích kỹ thuật"
        ],
        "zh-Hans": [
            "技能佐证", "佐证描述可观察的成果，不代表技能等级或认证。", "尚未记录",
            "佐证", "本机佐证记录不可用，未修改任何数据。", "记录一项成果",
            "类型", "这项佐证说明了什么", "参考资料（可选）",
            "保存佐证", "历史记录", "尚无已保存的佐证。",
            "佐证已保存在此设备上。", "无法保存佐证。", "安全",
            "计算机网络", "可复现的实验", "Git / PR",
            "测试", "项目", "技术说明"
        ],
    ]
}
