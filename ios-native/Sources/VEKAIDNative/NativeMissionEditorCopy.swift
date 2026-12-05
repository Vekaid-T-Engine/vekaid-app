import Foundation

struct NativeMissionEditorCopy {
    enum Key: Int, CaseIterable {
        case context, contextPrompt, outcome, outcomePrompt, verification, constraints, acceptance, tests
        case evidence, evidencePrompt, linkPolicy, limits, saveFailure, details, save
    }

    private let row: [Substring]
    private let locale: Locale

    init(_ language: NativeShellLocale) {
        row = Self.row(for: language.identifier)
        locale = language.locale
    }

    func text(_ key: Key) -> String {
        let template = String(row[key.rawValue])
        guard key == .limits else { return template }
        let format = NumberFormatter()
        format.locale = locale
        format.numberStyle = .decimal
        func digit(_ count: Int) -> String {
            "\u{2068}" + (format.string(from: NSNumber(value: count)) ?? String(count)) + "\u{2069}"
        }
        return template.replacingOccurrences(of: "{title}", with: digit(NativeMissionChanges.maxTitle))
            .replacingOccurrences(of: "{note}", with: digit(NativeMissionChanges.maxNote))
    }

    static func complete(_ identifier: String) -> Bool {
        guard let value = translations[identifier] else { return false }
        let row = value.split(separator: "|", omittingEmptySubsequences: false)
        return row.count == Key.allCases.count &&
            row.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } &&
            row[Key.limits.rawValue].contains("{title}") && row[Key.limits.rawValue].contains("{note}")
    }

    private static func row(for code: String) -> [Substring] {
        let result = (translations[code] ?? french).split(separator: "|", omittingEmptySubsequences: false)
        return result.count == Key.allCases.count ? result : french.split(separator: "|")
    }

    private static let french = "Contexte|Contexte de la mission|Résultat attendu|Un résultat observable|Exécution et vérification|Contraintes|Critères d’acceptation|Tests|Preuve|Note, référence ou lien|Aucun lien n’est ouvert automatiquement.|Titre : {title} caractères maximum. Chaque note : {note} caractères maximum.|Échec de l’enregistrement. La mission n’a pas été modifiée.|Détail de mission|Enregistrer"

    private static let translations = [
        "fr": french,
        "en": "Context|Mission context|Expected outcome|An observable outcome|Execution and verification|Constraints|Acceptance criteria|Tests|Evidence|Note, reference or link|Links are never opened automatically.|Title: up to {title} characters. Each note: up to {note} characters.|Could not save. The mission was not changed.|Mission details|Save",
        "ar": "السياق|سياق المهمة|النتيجة المتوقعة|نتيجة قابلة للملاحظة|التنفيذ والتحقق|القيود|معايير القبول|الاختبارات|الدليل|ملاحظة أو مرجع أو رابط|لا تُفتح الروابط تلقائيًا.|العنوان: {title} حرفًا كحد أقصى. كل ملاحظة: {note} حرفًا كحد أقصى.|تعذّر الحفظ. لم تتغير المهمة.|تفاصيل المهمة|حفظ",
        "de": "Kontext|Aufgabenkontext|Erwartetes Ergebnis|Ein überprüfbares Ergebnis|Ausführung und Überprüfung|Einschränkungen|Abnahmekriterien|Tests|Nachweis|Notiz, Verweis oder Link|Links werden nicht automatisch geöffnet.|Titel: höchstens {title} Zeichen. Je Notiz: höchstens {note} Zeichen.|Speichern fehlgeschlagen. Die Aufgabe wurde nicht geändert.|Aufgabendetails|Speichern",
        "es": "Contexto|Contexto de la misión|Resultado esperado|Un resultado observable|Ejecución y verificación|Restricciones|Criterios de aceptación|Pruebas|Evidencia|Nota, referencia o enlace|Los enlaces no se abren automáticamente.|Título: hasta {title} caracteres. Cada nota: hasta {note} caracteres.|No se pudo guardar. La misión no se modificó.|Detalles de la misión|Guardar",
        "hi": "संदर्भ|मिशन का संदर्भ|अपेक्षित परिणाम|ऐसा परिणाम जिसे देखा जा सके|कार्यान्वयन और सत्यापन|सीमाएँ|स्वीकृति के मानदंड|परीक्षण|प्रमाण|नोट, संदर्भ या लिंक|लिंक अपने आप नहीं खुलते।|शीर्षक: अधिकतम {title} वर्ण। हर नोट: अधिकतम {note} वर्ण।|सहेजा नहीं जा सका। मिशन में कोई बदलाव नहीं हुआ।|मिशन का विवरण|सहेजें",
        "id": "Konteks|Konteks misi|Hasil yang diharapkan|Hasil yang dapat diamati|Pelaksanaan dan verifikasi|Batasan|Kriteria penerimaan|Pengujian|Bukti|Catatan, referensi, atau tautan|Tautan tidak dibuka otomatis.|Judul: maksimal {title} karakter. Setiap catatan: maksimal {note} karakter.|Gagal menyimpan. Misi tidak diubah.|Rincian misi|Simpan",
        "it": "Contesto|Contesto della missione|Risultato atteso|Un risultato osservabile|Esecuzione e verifica|Vincoli|Criteri di accettazione|Test|Evidenza|Nota, riferimento o link|I link non si aprono automaticamente.|Titolo: massimo {title} caratteri. Ogni nota: massimo {note} caratteri.|Salvataggio non riuscito. La missione non è stata modificata.|Dettagli della missione|Salva",
        "ja": "背景|ミッションの背景|期待する結果|確認できる結果|実施と確認|制約|完了の判定基準|テスト|証跡|メモ、参照先、またはリンク|リンクは自動で開きません。|タイトルは最大{title}文字、各メモは最大{note}文字です。|保存できませんでした。ミッションは変更されていません。|ミッションの詳細|保存",
        "ko": "맥락|미션의 배경|기대 결과|관찰 가능한 결과|실행 및 검증|제약 조건|수락 기준|테스트|증빙|메모, 참조 또는 링크|링크는 자동으로 열리지 않습니다.|제목은 최대 {title}자, 각 메모는 최대 {note}자입니다.|저장하지 못했습니다. 미션은 변경되지 않았습니다.|미션 상세|저장",
        "nl": "Context|Context van de missie|Verwacht resultaat|Een waarneembaar resultaat|Uitvoering en controle|Beperkingen|Acceptatiecriteria|Tests|Bewijs|Notitie, verwijzing of link|Links worden nooit automatisch geopend.|Titel: maximaal {title} tekens. Elke notitie: maximaal {note} tekens.|Opslaan mislukt. De missie is niet gewijzigd.|Missiedetails|Opslaan",
        "pt": "Contexto|Contexto da missão|Resultado esperado|Um resultado observável|Execução e verificação|Restrições|Critérios de aceitação|Testes|Evidência|Nota, referência ou link|Os links não são abertos automaticamente.|Título: até {title} caracteres. Cada nota: até {note} caracteres.|Não foi possível salvar. A missão não foi alterada.|Detalhes da missão|Salvar",
        "ru": "Контекст|Контекст задачи|Ожидаемый результат|Результат, который можно проверить|Выполнение и проверка|Ограничения|Критерии приёмки|Тесты|Подтверждение|Заметка, источник или ссылка|Ссылки не открываются автоматически.|Заголовок: до {title} знаков. Каждая заметка: до {note} знаков.|Не удалось сохранить. Задача не изменена.|Сведения о задаче|Сохранить",
        "tr": "Bağlam|Görev bağlamı|Beklenen sonuç|Gözlemlenebilir bir sonuç|Uygulama ve doğrulama|Kısıtlar|Kabul ölçütleri|Testler|Kanıt|Not, kaynak veya bağlantı|Bağlantılar otomatik olarak açılmaz.|Başlık: en fazla {title} karakter. Her not: en fazla {note} karakter.|Kaydedilemedi. Görev değiştirilmedi.|Görev ayrıntıları|Kaydet",
        "vi": "Bối cảnh|Bối cảnh nhiệm vụ|Kết quả mong đợi|Kết quả có thể quan sát|Thực hiện và kiểm chứng|Ràng buộc|Tiêu chí chấp nhận|Kiểm thử|Minh chứng|Ghi chú, tham chiếu hoặc liên kết|Liên kết không tự động mở.|Tiêu đề: tối đa {title} ký tự. Mỗi ghi chú: tối đa {note} ký tự.|Không thể lưu. Nhiệm vụ không bị thay đổi.|Chi tiết nhiệm vụ|Lưu",
        "zh-Hans": "背景|任务背景|预期成果|可观察的成果|执行与验证|约束|验收标准|测试|佐证|备注、引用或链接|链接不会自动打开。|标题最多 {title} 个字符，每条备注最多 {note} 个字符。|无法保存。任务未更改。|任务详情|保存"
    ]
}
