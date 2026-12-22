/// Presentation only; status and provenance are claims from a historical imported report.
enum NativeClaudeObservationsCopy {
    enum Key: Int, CaseIterable {
        case introduction, importReport, invalid, observedAt, reportedStatus, all, clear, noReport
        case sessions, noResults, benefit, reportedState, evidence, nextNotRun, search, title
        case limit, userAction, unverified, inProgress, complete, screenshot, manualExport, githubReport
    }

    static var supportedLocales: Set<String> { Set(labels.keys) }

    static func text(_ key: Key, _ language: NativeShellLocale) -> String {
        (labels[language.identifier] ?? labels["en"]!)[key.rawValue]
    }

    static func status(_ status: NativeClaudeObservations.Status, _ language: NativeShellLocale) -> String {
        switch status {
        case .stoppedLimit: return text(.limit, language)
        case .waitingUser: return text(.userAction, language)
        case .notVerified: return text(.unverified, language)
        case .workingReported: return text(.inProgress, language)
        case .completedReported: return text(.complete, language)
        }
    }

    static func source(_ source: NativeClaudeObservations.Source, _ language: NativeShellLocale) -> String {
        switch source {
        case .userScreenshot: return text(.screenshot, language)
        case .manualExport: return text(.manualExport, language)
        case .githubReport: return text(.githubReport, language)
        }
    }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = labels[locale] else { return false }
        return row.count == Key.allCases.count && row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": [
            "Rapport historique en lecture seule. Pas de connexion à Claude ni de commande envoyée.", "Importer un rapport Claude", "Rapport invalide ou antérieur. L’observation affichée est conservée.",
            "Observé le", "Statut déclaré", "Tous",
            "Retirer de l’affichage", "Aucun rapport importé.", "Sessions observées",
            "Aucun résultat.", "Utilité", "État rapporté",
            "Éléments rapportés", "Suite indiquée, non exécutée", "Chercher une session",
            "Sessions Claude", "Limite signalée", "Intervention signalée",
            "Non vérifié", "Déclaré en cours", "Déclaré terminé",
            "Source déclarée : capture utilisateur", "Source déclarée : export manuel", "Source déclarée : rapport GitHub"
        ],
        "en": [
            "Read-only historical report. No connection to Claude and no commands sent.", "Import a Claude report", "Invalid or older report. The displayed observation has been kept.",
            "Observed at", "Reported status", "All",
            "Clear from view", "No report imported.", "Observed sessions",
            "No results.", "Benefit", "Reported state",
            "Reported evidence", "Reported next step, not executed", "Search observations",
            "Claude sessions", "Limit reported", "User action reported",
            "Unverified", "Reported in progress", "Reported complete",
            "Reported source: user screenshot", "Reported source: manual export", "Reported source: GitHub report"
        ],
        "ar": [
            "تقرير سابق للقراءة فقط. لا اتصال بـ Claude ولم تُرسَل أي أوامر.", "استيراد تقرير Claude", "التقرير غير صالح أو أقدم. تم الاحتفاظ بالرصد المعروض.",
            "وقت الرصد", "الحالة المُبلّغ عنها", "الكل",
            "إزالة من العرض", "لم يُستورد أي تقرير.", "الجلسات المرصودة",
            "لا نتائج.", "الفائدة", "الوضع المُبلّغ عنه",
            "الأدلة المُبلّغ عنها", "الخطوة التالية المُبلّغ عنها، لم تُنفّذ", "البحث في عمليات الرصد",
            "جلسات Claude", "تم الإبلاغ عن بلوغ حدّ", "تم الإبلاغ عن حاجة إلى تدخّل المستخدم",
            "لم يتم التحقق", "أُبلغ أنه قيد التنفيذ", "أُبلغ أنه مكتمل",
            "المصدر المُبلّغ عنه: لقطة شاشة من المستخدم", "المصدر المُبلّغ عنه: تصدير يدوي", "المصدر المُبلّغ عنه: تقرير GitHub"
        ],
        "de": [
            "Historischer Bericht, nur lesbar. Keine Verbindung zu Claude und keine Befehle gesendet.", "Claude-Bericht importieren", "Der Bericht ist ungültig oder älter. Die angezeigte Beobachtung bleibt erhalten.",
            "Erfasst am", "Gemeldeter Status", "Alle",
            "Aus der Anzeige entfernen", "Kein Bericht importiert.", "Beobachtete Sitzungen",
            "Keine Ergebnisse.", "Nutzen", "Gemeldete Lage",
            "Gemeldete Nachweise", "Gemeldeter nächster Schritt, nicht ausgeführt", "Beobachtungen suchen",
            "Claude-Sitzungen", "Limit gemeldet", "Nutzereingriff gemeldet",
            "Nicht verifiziert", "Als laufend gemeldet", "Als abgeschlossen gemeldet",
            "Gemeldete Quelle: Screenshot des Nutzers", "Gemeldete Quelle: manueller Export", "Gemeldete Quelle: GitHub-Bericht"
        ],
        "es": [
            "Informe histórico de solo lectura. No se conectó con Claude ni se enviaron comandos.", "Importar un informe de Claude", "El informe no es válido o es más antiguo. Se ha conservado la observación mostrada.",
            "Observado el", "Estado declarado", "Todos",
            "Quitar de la vista", "No se ha importado ningún informe.", "Sesiones observadas",
            "No hay resultados.", "Utilidad", "Situación declarada",
            "Evidencia declarada", "Siguiente paso declarado, no ejecutado", "Buscar observaciones",
            "Sesiones de Claude", "Límite notificado", "Intervención del usuario notificada",
            "No verificado", "Declarado en curso", "Declarado completado",
            "Fuente declarada: captura del usuario", "Fuente declarada: exportación manual", "Fuente declarada: informe de GitHub"
        ],
        "hi": [
            "केवल पढ़ने के लिए पुरानी रिपोर्ट। Claude से कोई कनेक्शन नहीं है और कोई कमांड नहीं भेजी गई।", "Claude रिपोर्ट इंपोर्ट करें", "रिपोर्ट अमान्य या पुरानी है। दिखाई जा रही टिप्पणी बरकरार है।",
            "अवलोकन का समय", "रिपोर्ट की गई स्थिति", "सभी",
            "दृश्य से हटाएँ", "कोई रिपोर्ट इंपोर्ट नहीं हुई।", "देखे गए सत्र",
            "कोई परिणाम नहीं।", "उपयोगिता", "बताई गई स्थिति",
            "बताए गए प्रमाण", "बताया गया अगला कदम, किया नहीं गया", "अवलोकन खोजें",
            "Claude सत्र", "सीमा की सूचना मिली", "उपयोगकर्ता की कार्रवाई की सूचना मिली",
            "सत्यापित नहीं", "जारी होने की सूचना मिली", "पूरा होने की सूचना मिली",
            "बताया गया स्रोत: उपयोगकर्ता का स्क्रीनशॉट", "बताया गया स्रोत: मैन्युअल एक्सपोर्ट", "बताया गया स्रोत: GitHub रिपोर्ट"
        ],
        "id": [
            "Laporan historis hanya-baca. Tidak terhubung ke Claude dan tidak ada perintah yang dikirim.", "Impor laporan Claude", "Laporan tidak valid atau lebih lama. Pengamatan yang ditampilkan dipertahankan.",
            "Diamati pada", "Status yang dilaporkan", "Semua",
            "Hapus dari tampilan", "Belum ada laporan yang diimpor.", "Sesi yang diamati",
            "Tidak ada hasil.", "Manfaat", "Kondisi yang dilaporkan",
            "Bukti yang dilaporkan", "Langkah berikutnya yang dilaporkan, belum dijalankan", "Cari pengamatan",
            "Sesi Claude", "Batas dilaporkan", "Tindakan pengguna dilaporkan",
            "Belum diverifikasi", "Dilaporkan sedang berlangsung", "Dilaporkan selesai",
            "Sumber yang dilaporkan: tangkapan layar pengguna", "Sumber yang dilaporkan: ekspor manual", "Sumber yang dilaporkan: laporan GitHub"
        ],
        "it": [
            "Report storico in sola lettura. Nessuna connessione a Claude e nessun comando inviato.", "Importa un report di Claude", "Report non valido o precedente. L’osservazione visualizzata è stata mantenuta.",
            "Osservato il", "Stato dichiarato", "Tutti",
            "Rimuovi dalla vista", "Nessun report importato.", "Sessioni osservate",
            "Nessun risultato.", "Utilità", "Situazione riportata",
            "Prove riportate", "Passo successivo indicato, non eseguito", "Cerca osservazioni",
            "Sessioni di Claude", "Limite segnalato", "Intervento dell’utente segnalato",
            "Non verificato", "Dichiarato in corso", "Dichiarato completato",
            "Fonte dichiarata: schermata dell’utente", "Fonte dichiarata: esportazione manuale", "Fonte dichiarata: report GitHub"
        ],
        "ja": [
            "読み取り専用の過去レポートです。Claude に接続せず、コマンドも送信しません。", "Claude のレポートを読み込む", "レポートが無効、または表示中のものより古いため、現在の記録を保持しました。",
            "観測日時", "報告されたステータス", "すべて",
            "表示から消去", "レポートは読み込まれていません。", "観測されたセッション",
            "該当する結果はありません。", "得られた効果", "報告された状況",
            "報告された証拠", "報告された次の手順（未実行）", "観測記録を検索",
            "Claude セッション", "上限に達したとの報告", "ユーザー対応が必要との報告",
            "未検証", "進行中との報告", "完了したとの報告",
            "報告された出典：ユーザーのスクリーンショット", "報告された出典：手動で書き出したファイル", "報告された出典：GitHub レポート"
        ],
        "ko": [
            "읽기 전용 과거 보고서입니다. Claude에 연결하지 않으며 명령을 보내지 않습니다.", "Claude 보고서 가져오기", "보고서가 유효하지 않거나 더 오래되었습니다. 표시된 기록을 유지했습니다.",
            "관측 시각", "보고된 상태", "전체",
            "화면에서 지우기", "가져온 보고서가 없습니다.", "관측된 세션",
            "결과가 없습니다.", "효용", "보고된 상황",
            "보고된 증거", "보고된 다음 단계(실행되지 않음)", "관측 기록 검색",
            "Claude 세션", "한도 도달 보고됨", "사용자 조치 필요 보고됨",
            "검증되지 않음", "진행 중으로 보고됨", "완료로 보고됨",
            "보고된 출처: 사용자 화면 캡처", "보고된 출처: 수동 내보내기", "보고된 출처: GitHub 보고서"
        ],
        "nl": [
            "Historisch rapport, alleen-lezen. Geen verbinding met Claude en geen opdrachten verzonden.", "Claude-rapport importeren", "Het rapport is ongeldig of ouder. De getoonde waarneming blijft behouden.",
            "Waargenomen op", "Gemelde status", "Alles",
            "Uit weergave verwijderen", "Geen rapport geïmporteerd.", "Waargenomen sessies",
            "Geen resultaten.", "Nut", "Gemelde situatie",
            "Gemeld bewijs", "Gemelde vervolgstap, niet uitgevoerd", "Waarnemingen zoeken",
            "Claude-sessies", "Limiet gemeld", "Gebruikersactie gemeld",
            "Niet geverifieerd", "Als bezig gemeld", "Als voltooid gemeld",
            "Gemelde bron: schermafbeelding van gebruiker", "Gemelde bron: handmatige export", "Gemelde bron: GitHub-rapport"
        ],
        "pt": [
            "Relatório histórico só de leitura. Não houve ligação ao Claude nem foram enviados comandos.", "Importar um relatório do Claude", "O relatório é inválido ou mais antigo. A observação apresentada foi conservada.",
            "Observado em", "Estado declarado", "Todos",
            "Retirar da vista", "Nenhum relatório importado.", "Sessões observadas",
            "Nenhum resultado.", "Utilidade", "Situação reportada",
            "Provas reportadas", "Próximo passo reportado, não executado", "Pesquisar observações",
            "Sessões do Claude", "Limite reportado", "Intervenção do utilizador reportada",
            "Não verificado", "Reportado como em curso", "Reportado como concluído",
            "Fonte reportada: captura de ecrã do utilizador", "Fonte reportada: exportação manual", "Fonte reportada: relatório GitHub"
        ],
        "ru": [
            "Исторический отчёт только для чтения. Подключения к Claude не было, команды не отправлялись.", "Импортировать отчёт Claude", "Отчёт недействителен или старее. Отображаемое наблюдение сохранено.",
            "Дата наблюдения", "Заявленный статус", "Все",
            "Убрать из просмотра", "Отчёт не импортирован.", "Наблюдавшиеся сеансы",
            "Нет результатов.", "Практическая польза", "Сообщённое состояние",
            "Сообщённые подтверждения", "Указанный следующий шаг, не выполнен", "Поиск по наблюдениям",
            "Сеансы Claude", "Сообщалось об ограничении", "Сообщалось о необходимости действия пользователя",
            "Не проверено", "Указано, что работа идёт", "Указано, что работа завершена",
            "Указанный источник: снимок экрана пользователя", "Указанный источник: ручной экспорт", "Указанный источник: отчёт GitHub"
        ],
        "tr": [
            "Salt okunur geçmiş rapor. Claude’a bağlanılmadı ve komut gönderilmedi.", "Claude raporunu içe aktar", "Rapor geçersiz veya daha eski. Görüntülenen gözlem korundu.",
            "Gözlem zamanı", "Bildirilen durum", "Tümü",
            "Görünümden kaldır", "Rapor içe aktarılmadı.", "Gözlemlenen oturumlar",
            "Sonuç yok.", "Fayda", "Bildirilen mevcut durum",
            "Bildirilen kanıtlar", "Bildirilen sonraki adım, uygulanmadı", "Gözlemlerde ara",
            "Claude oturumları", "Sınıra ulaşıldığı bildirildi", "Kullanıcı müdahalesi gerektiği bildirildi",
            "Doğrulanmadı", "Sürdüğü bildirildi", "Tamamlandığı bildirildi",
            "Bildirilen kaynak: kullanıcı ekran görüntüsü", "Bildirilen kaynak: elle dışa aktarma", "Bildirilen kaynak: GitHub raporu"
        ],
        "vi": [
            "Báo cáo lịch sử chỉ đọc. Không kết nối với Claude và không gửi lệnh nào.", "Nhập báo cáo Claude", "Báo cáo không hợp lệ hoặc cũ hơn. Vẫn giữ bản ghi đang hiển thị.",
            "Thời điểm quan sát", "Trạng thái được báo cáo", "Tất cả",
            "Gỡ khỏi chế độ xem", "Chưa nhập báo cáo nào.", "Các phiên được quan sát",
            "Không có kết quả.", "Lợi ích", "Tình trạng được báo cáo",
            "Bằng chứng được báo cáo", "Bước tiếp theo được báo cáo, chưa thực hiện", "Tìm trong các bản ghi",
            "Phiên Claude", "Đã báo cáo đạt giới hạn", "Đã báo cáo cần người dùng can thiệp",
            "Chưa xác minh", "Được báo cáo đang thực hiện", "Được báo cáo đã hoàn thành",
            "Nguồn được báo cáo: ảnh chụp màn hình của người dùng", "Nguồn được báo cáo: bản xuất thủ công", "Nguồn được báo cáo: báo cáo GitHub"
        ],
        "zh-Hans": [
            "只读历史报告，不会连接 Claude，也不会发送命令。", "导入 Claude 报告", "报告无效或更旧，保留当前显示的记录。",
            "观察时间", "报告的状态", "全部",
            "从视图移除", "尚未导入报告。", "观察到的会话",
            "没有结果。", "用途", "报告的情况",
            "报告的证据", "报告的后续步骤，未执行", "搜索观察记录",
            "Claude 会话", "报告已达到限制", "报告需要用户操作",
            "未经验证", "报告正在进行", "报告已完成",
            "报告的来源：用户截图", "报告的来源：手动导出", "报告的来源：GitHub 报告"
        ],
    ]
}
