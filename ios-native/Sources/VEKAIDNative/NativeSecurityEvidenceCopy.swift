import Foundation

enum NativeSecurityEvidenceCopy {
    enum Key: Int, CaseIterable {
        case title, audit, urls, passed, warnings, failed, workflowFailure, passive, bandit
        case evidence, review, historic, original, history, remedies, clicks, cache, addresses
    }

    static func text(_ key: Key, _ language: String) -> String {
        if let row = words[language], row.count == Key.allCases.count { return row[key.rawValue] }
        return words["en"]?[key.rawValue] ?? ""
    }

    static func workflowFailure(language: NativeShellLocale) -> String {
        let code = NativeSecurityEvidence.workflowExitCode.formatted(.number.locale(language.locale))
        let displayed = language.isRightToLeft ? "\u{2068}" + code + "\u{2069}" : code
        return text(.workflowFailure, language.identifier).replacingOccurrences(of: "{code}", with: displayed)
    }

    static func hasCompleteCopy(_ language: String) -> Bool {
        guard let row = words[language], row.count == Key.allCases.count else { return false }
        return row.allSatisfy { !$0.isEmpty }
    }

    private static let words: [String: [String]] = [
        "fr": [
            "Centre de sécurité", "Audit Web de référence", "URL examinées", "Contrôles réussis", "Avertissements", "Règles FAIL",
            "Cette exécution GitHub a échoué (code {code}). Zéro règle FAIL ne signifie pas que le workflow a réussi.",
            "Scan passif sur une copie locale du site. Les avertissements ne sont pas des vulnérabilités confirmées. Aucun résultat de test actif n’est présenté ici.",
            "Le scan Bandit de référence était incomplet ; le contrôle corrigé est documenté dans la PR nº 103.",
            "Preuves publiques", "Points à vérifier", "Ce rapport historique ne mesure pas votre appareil. Cet écran ne lance aucun scan.",
            "Rapport original", "Historique des analyses", "Suivi des corrections", "Protection contre le détournement de clic", "Mise en cache", "Divulgation d’adresses IP privées"
        ],
        "en": [
            "Security Center", "Reference web audit", "URLs checked", "Passed rules", "Warnings", "Failed rules",
            "This GitHub run failed (exit code {code}). Zero failed rules does not mean the workflow passed.",
            "Passive scan of a local copy of the site. Warnings are not confirmed vulnerabilities. No active test result is presented here.",
            "The reference Bandit scan was incomplete; the corrected check is documented in PR #103.",
            "Public evidence", "Review items", "This historical report does not measure your device. This screen does not launch scans.",
            "Original report", "Scan history", "Remediation tracking", "Clickjacking protection", "Caching", "Private IP disclosure"
        ],
        "ar": [
            "مركز الأمان", "تدقيق الويب المرجعي", "عناوين URL التي فُحصت", "القواعد الناجحة", "التحذيرات", "القواعد التي فشلت",
            "فشل هذا التشغيل على GitHub (رمز الخروج {code}). عدم فشل أي قاعدة لا يعني نجاح سير العمل.",
            "فحص سلبي لنسخة محلية من الموقع. التحذيرات ليست ثغرات مؤكدة. لا تُعرض هنا نتائج اختبارات نشطة.",
            "لم يكتمل فحص Bandit المرجعي. وُثِّق الفحص المصحح في طلب السحب رقم 103.",
            "أدلة عامة", "نقاط للمراجعة", "هذا تقرير سابق لا يفحص جهازك. لا تبدأ هذه الشاشة أي فحص.",
            "التقرير الأصلي", "سجل الفحوص", "متابعة التصحيحات", "الحماية من اختطاف النقرات", "التخزين المؤقت", "كشف عناوين IP الخاصة"
        ],
        "de": [
            "Sicherheitscenter", "Referenz-Webaudit", "Geprüfte URLs", "Bestandene Regeln", "Warnungen", "Fehlgeschlagene Regeln",
            "Dieser GitHub-Lauf ist fehlgeschlagen (Exitcode {code}). Keine fehlgeschlagene Regel bedeutet nicht, dass der Workflow erfolgreich war.",
            "Passiver Scan einer lokalen Kopie der Website. Warnungen sind keine bestätigten Schwachstellen. Hier werden keine aktiven Testergebnisse angezeigt.",
            "Der Bandit-Referenzscan war unvollständig. Die korrigierte Prüfung ist in PR Nr. 103 dokumentiert.",
            "Öffentliche Nachweise", "Prüfpunkte", "Dieser historische Bericht prüft dein Gerät nicht. Diese Ansicht startet keine Scans.",
            "Originalbericht", "Scanverlauf", "Nachverfolgung der Korrekturen", "Schutz vor Clickjacking", "Zwischenspeicherung", "Offenlegung privater IP-Adressen"
        ],
        "es": [
            "Centro de seguridad", "Auditoría web de referencia", "URL revisadas", "Reglas superadas", "Advertencias", "Reglas fallidas",
            "Esta ejecución de GitHub falló (código de salida {code}). Que no haya reglas fallidas no significa que el flujo haya terminado correctamente.",
            "Análisis pasivo de una copia local del sitio. Las advertencias no son vulnerabilidades confirmadas. Aquí no se muestran resultados de pruebas activas.",
            "El análisis de referencia de Bandit quedó incompleto. La comprobación corregida se documenta en la PR n.º 103.",
            "Evidencias públicas", "Puntos de revisión", "Este informe histórico no analiza tu dispositivo. Esta pantalla no inicia análisis.",
            "Informe original", "Historial de análisis", "Seguimiento de correcciones", "Protección contra el secuestro de clics", "Uso de caché", "Divulgación de direcciones IP privadas"
        ],
        "hi": [
            "सुरक्षा केंद्र", "संदर्भ वेब ऑडिट", "जाँचे गए URL", "सफल नियम", "चेतावनियाँ", "असफल नियम",
            "GitHub पर यह रन विफल रहा (एग्ज़िट कोड {code})। किसी नियम का असफल न होना पूरे वर्कफ़्लो की सफलता नहीं दर्शाता।",
            "साइट की स्थानीय प्रति का निष्क्रिय स्कैन। चेतावनियाँ पुष्ट कमज़ोरियाँ नहीं हैं। यहाँ सक्रिय परीक्षण के परिणाम नहीं दिखाए गए हैं।",
            "संदर्भ Bandit स्कैन अधूरा था। सुधारी गई जाँच का विवरण PR संख्या 103 में है।",
            "सार्वजनिक साक्ष्य", "समीक्षा के बिंदु", "यह पुरानी रिपोर्ट आपके डिवाइस की जाँच नहीं करती। इस स्क्रीन से कोई स्कैन शुरू नहीं होता।",
            "मूल रिपोर्ट", "स्कैन का इतिहास", "सुधारों की स्थिति", "क्लिकजैकिंग से सुरक्षा", "कैशिंग", "निजी IP पतों का खुलासा"
        ],
        "id": [
            "Pusat Keamanan", "Audit web rujukan", "URL yang diperiksa", "Aturan yang lulus", "Peringatan", "Aturan yang gagal",
            "Eksekusi GitHub ini gagal (kode keluar {code}). Tidak ada aturan yang gagal bukan berarti alur kerja berhasil.",
            "Pemindaian pasif terhadap salinan lokal situs. Peringatan bukan kerentanan yang telah dikonfirmasi. Tidak ada hasil pengujian aktif di sini.",
            "Pemindaian rujukan Bandit tidak selesai. Pemeriksaan yang diperbaiki didokumentasikan di PR #103.",
            "Bukti publik", "Poin peninjauan", "Laporan terdahulu ini tidak memeriksa perangkat Anda. Layar ini tidak memulai pemindaian.",
            "Laporan asli", "Riwayat pemindaian", "Pelacakan perbaikan", "Perlindungan dari pembajakan klik", "Penyimpanan cache", "Pengungkapan alamat IP privat"
        ],
        "it": [
            "Centro sicurezza", "Audit web di riferimento", "URL esaminati", "Regole superate", "Avvisi", "Regole non superate",
            "Questa esecuzione su GitHub è fallita (codice di uscita {code}). Nessuna regola fallita non implica che il workflow sia riuscito.",
            "Scansione passiva di una copia locale del sito. Gli avvisi non sono vulnerabilità confermate. Qui non vengono mostrati risultati di test attivi.",
            "La scansione Bandit di riferimento era incompleta. Il controllo corretto è documentato nella PR n. 103.",
            "Evidenze pubbliche", "Punti da verificare", "Questo rapporto storico non esamina il dispositivo. Questa schermata non avvia scansioni.",
            "Rapporto originale", "Cronologia delle scansioni", "Monitoraggio delle correzioni", "Protezione dal clickjacking", "Uso della cache", "Divulgazione di indirizzi IP privati"
        ],
        "ja": [
            "セキュリティセンター", "参考用ウェブ監査", "確認したURL", "合格したルール", "警告", "不合格のルール",
            "このGitHub実行は失敗しました（終了コード {code}）。不合格のルールが0件でも、ワークフローが成功したとは限りません。",
            "サイトのローカルコピーを対象としたパッシブスキャンです。警告は確認済みの脆弱性ではありません。アクティブテストの結果は表示していません。",
            "参考用のBanditスキャンは未完了でした。修正後のチェックはPR #103に記録されています。",
            "公開されている証拠", "要確認項目", "これは過去のレポートであり、この端末を検査したものではありません。この画面からスキャンは実行されません。",
            "元のレポート", "スキャン履歴", "修正状況", "クリックジャッキング対策", "キャッシュ", "プライベートIPアドレスの漏えい"
        ],
        "ko": [
            "보안 센터", "참고 웹 감사", "검사한 URL", "통과한 규칙", "경고", "실패한 규칙",
            "이 GitHub 실행은 실패했습니다(종료 코드 {code}). 실패한 규칙이 0개라고 해서 워크플로가 성공한 것은 아닙니다.",
            "사이트의 로컬 사본을 대상으로 한 수동적 검사입니다. 경고는 확인된 취약점이 아닙니다. 능동 테스트 결과는 여기에 표시되지 않습니다.",
            "참고 Bandit 검사가 완료되지 않았습니다. 수정된 검사는 PR #103에 기록되어 있습니다.",
            "공개 증거", "검토 항목", "이 과거 보고서는 현재 기기를 검사하지 않습니다. 이 화면에서는 검사를 시작하지 않습니다.",
            "원본 보고서", "검사 기록", "수정 내역", "클릭재킹 방지", "캐싱", "사설 IP 주소 노출"
        ],
        "nl": [
            "Beveiligingscentrum", "Referentieaudit van de website", "Gecontroleerde URL’s", "Geslaagde regels", "Waarschuwingen", "Mislukte regels",
            "Deze GitHub-uitvoering is mislukt (afsluitcode {code}). Nul mislukte regels betekent niet dat de workflow is geslaagd.",
            "Passieve scan van een lokale kopie van de website. Waarschuwingen zijn geen bevestigde kwetsbaarheden. Hier staan geen resultaten van actieve tests.",
            "De Bandit-referentiescan was onvolledig. De gecorrigeerde controle is gedocumenteerd in PR #103.",
            "Openbaar bewijs", "Controlepunten", "Dit historische rapport onderzoekt je apparaat niet. Dit scherm start geen scans.",
            "Oorspronkelijk rapport", "Scangeschiedenis", "Correcties volgen", "Bescherming tegen clickjacking", "Caching", "Blootstelling van privé-IP-adressen"
        ],
        "pt": [
            "Centro de segurança", "Auditoria web de referência", "URLs verificadas", "Regras aprovadas", "Avisos", "Regras reprovadas",
            "Esta execução no GitHub falhou (código de saída {code}). Zero regras reprovadas não significa que o fluxo de trabalho foi bem-sucedido.",
            "Análise passiva de uma cópia local do site. Os avisos não são vulnerabilidades confirmadas. Não são apresentados resultados de testes ativos.",
            "A análise de referência do Bandit ficou incompleta. A verificação corrigida está documentada no PR #103.",
            "Evidências públicas", "Pontos a rever", "Este relatório histórico não verifica o seu dispositivo. Este ecrã não inicia análises.",
            "Relatório original", "Histórico de análises", "Acompanhamento de correções", "Proteção contra sequestro de cliques", "Cache", "Divulgação de endereços IP privados"
        ],
        "ru": [
            "Центр безопасности", "Справочный веб-аудит", "Проверено URL", "Пройденные правила", "Предупреждения", "Непройденные правила",
            "Этот запуск GitHub завершился ошибкой (код выхода {code}). Отсутствие непройденных правил не означает успех всего процесса.",
            "Пассивное сканирование локальной копии сайта. Предупреждения — не подтверждённые уязвимости. Результаты активных проверок здесь не показаны.",
            "Справочная проверка Bandit не была завершена. Исправленная проверка описана в PR № 103.",
            "Публичные материалы", "Пункты для проверки", "Этот архивный отчёт не проверяет ваше устройство. На этом экране сканирование не запускается.",
            "Исходный отчёт", "История сканирований", "Отслеживание исправлений", "Защита от перехвата кликов", "Кэширование", "Раскрытие частных IP-адресов"
        ],
        "tr": [
            "Güvenlik Merkezi", "Referans web denetimi", "İncelenen URL’ler", "Geçilen kurallar", "Uyarılar", "Başarısız kurallar",
            "Bu GitHub çalıştırması başarısız oldu (çıkış kodu {code}). Başarısız kural olmaması, iş akışının başarılı olduğu anlamına gelmez.",
            "Sitenin yerel bir kopyası üzerinde pasif tarama. Uyarılar doğrulanmış güvenlik açıkları değildir. Burada aktif test sonuçları gösterilmez.",
            "Referans Bandit taraması tamamlanmadı. Düzeltilen kontrol PR #103’te belgelenmiştir.",
            "Herkese açık kanıtlar", "İnceleme başlıkları", "Bu geçmiş rapor cihazınızı incelemez. Bu ekran tarama başlatmaz.",
            "Özgün rapor", "Tarama geçmişi", "Düzeltme takibi", "Tıklama hırsızlığına karşı koruma", "Önbellekleme", "Özel IP adreslerinin açığa çıkması"
        ],
        "vi": [
            "Trung tâm bảo mật", "Kiểm tra web tham chiếu", "URL đã kiểm tra", "Quy tắc đạt", "Cảnh báo", "Quy tắc không đạt",
            "Lần chạy GitHub này thất bại (mã thoát {code}). Không có quy tắc nào không đạt không có nghĩa là quy trình đã thành công.",
            "Quét thụ động trên bản sao cục bộ của trang web. Cảnh báo không phải là lỗ hổng đã được xác nhận. Không hiển thị kết quả kiểm thử chủ động ở đây.",
            "Lần quét Bandit tham chiếu chưa hoàn tất. Bước kiểm tra đã sửa được ghi trong PR #103.",
            "Bằng chứng công khai", "Mục cần xem xét", "Báo cáo trước đây không kiểm tra thiết bị của bạn. Màn hình này không khởi chạy quá trình quét.",
            "Báo cáo gốc", "Lịch sử quét", "Theo dõi khắc phục", "Chống chiếm quyền nhấp chuột", "Lưu vào bộ nhớ đệm", "Tiết lộ địa chỉ IP riêng tư"
        ],
        "zh-Hans": [
            "安全中心", "参考网站审计", "已检查的网址", "通过的规则", "警告", "未通过的规则",
            "此次 GitHub 运行失败（退出代码 {code}）。即便没有未通过的规则，也不代表工作流程已成功。",
            "这是对网站本地副本进行的被动扫描。警告并不代表已确认的漏洞。此处不展示主动测试结果。",
            "作为参考的 Bandit 扫描未完成。修正后的检查记录在 PR #103 中。",
            "公开证据", "待核查事项", "这份历史报告不检查你的设备。此页面不会启动扫描。",
            "原始报告", "扫描记录", "修复跟踪", "点击劫持防护", "缓存", "私有 IP 地址泄露"
        ]
    ]
}
