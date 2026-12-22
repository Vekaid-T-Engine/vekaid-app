import Foundation

enum NativeReleaseQualityCopy {
    enum Key: Int, CaseIterable {
        case retry, clearFilters, freeLaunch, diagnostics, crashesReceived, noDiagnostic, localDiagnostic
    }

    static func text(_ key: Key, _ locale: String) -> String {
        (rows[locale] ?? rows["en"]!)[key.rawValue]
    }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = rows[locale], row.count == Key.allCases.count else { return false }
        return row.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static let rows: [String: [String]] = [
        "fr": ["Réessayer", "Effacer les filtres", "VEKAID est gratuit dans cette version. Les abonnements ne sont pas proposés.", "Diagnostics sur cet appareil", "Rapports de plantage reçus", "Aucun rapport reçu. Cela ne prouve pas l’absence de plantage.", "Seuls le nombre de rapports de plantage reçus et la date de réception sont conservés sur cet appareil. Rien n’est envoyé automatiquement."],
        "en": ["Try again", "Clear filters", "VEKAID is free in this release. Subscriptions are not offered.", "On-device diagnostics", "Crash reports received", "No report received. This does not prove that no crash occurred.", "Only the number of crash reports received and the receipt date are kept on this device. Nothing is sent automatically."],
        "ar": ["حاول مرة أخرى", "مسح عوامل التصفية", "VEKAID مجاني في هذا الإصدار. الاشتراكات غير متاحة.", "التشخيص على الجهاز", "تقارير الأعطال المستلمة", "لم يتم استلام أي تقرير. هذا لا يثبت عدم حدوث عطل.", "يتم حفظ عدد تقارير الأعطال المستلمة وتاريخ استلامها فقط على هذا الجهاز. لا يتم إرسال أي شيء تلقائيًا."],
        "de": ["Erneut versuchen", "Filter zurücksetzen", "VEKAID ist in dieser Version kostenlos. Es werden keine Abonnements angeboten.", "Diagnose auf diesem Gerät", "Empfangene Absturzberichte", "Kein Bericht empfangen. Das beweist nicht, dass kein Absturz aufgetreten ist.", "Nur die Anzahl empfangener Absturzberichte und das Empfangsdatum bleiben auf diesem Gerät. Nichts wird automatisch gesendet."],
        "es": ["Reintentar", "Borrar filtros", "VEKAID es gratuito en esta versión. No se ofrecen suscripciones.", "Diagnóstico en este dispositivo", "Informes de fallos recibidos", "No se ha recibido ningún informe. Esto no demuestra que no haya habido fallos.", "Solo se conservan el número de informes de fallos recibidos y la fecha de recepción en este dispositivo. Nada se envía automáticamente."],
        "hi": ["फिर कोशिश करें", "फ़िल्टर हटाएँ", "इस संस्करण में VEKAID मुफ़्त है। सदस्यता उपलब्ध नहीं है।", "इस डिवाइस पर निदान", "प्राप्त क्रैश रिपोर्ट", "कोई रिपोर्ट प्राप्त नहीं हुई। इससे यह साबित नहीं होता कि कोई क्रैश नहीं हुआ।", "केवल प्राप्त क्रैश रिपोर्ट की संख्या और प्राप्ति की तारीख इस डिवाइस पर रखी जाती है। कुछ भी स्वतः नहीं भेजा जाता।"],
        "id": ["Coba lagi", "Hapus filter", "VEKAID gratis dalam rilis ini. Langganan tidak ditawarkan.", "Diagnostik di perangkat ini", "Laporan kerusakan diterima", "Belum ada laporan diterima. Ini bukan bukti bahwa tidak terjadi kerusakan.", "Hanya jumlah laporan kerusakan yang diterima dan tanggal penerimaan yang disimpan di perangkat ini. Tidak ada yang dikirim otomatis."],
        "it": ["Riprova", "Azzera filtri", "VEKAID è gratuito in questa versione. Non vengono offerti abbonamenti.", "Diagnostica sul dispositivo", "Segnalazioni di arresto ricevute", "Nessuna segnalazione ricevuta. Ciò non dimostra l’assenza di arresti anomali.", "Solo il numero delle segnalazioni di arresto ricevute e la data di ricezione sono conservati sul dispositivo. Nulla viene inviato automaticamente."],
        "ja": ["再試行", "フィルタをクリア", "このバージョンのVEKAIDは無料です。サブスクリプションは提供されません。", "端末内の診断", "受信したクラッシュレポート", "レポートは未受信です。クラッシュがないことを証明するものではありません。", "受信したクラッシュレポートの数と受信日のみを端末に保存します。自動送信は行いません。"],
        "ko": ["다시 시도", "필터 지우기", "이 버전의 VEKAID는 무료입니다. 구독은 제공되지 않습니다.", "기기 내 진단", "수신된 충돌 보고서", "수신된 보고서가 없습니다. 충돌이 없었다는 증거는 아닙니다.", "수신된 충돌 보고서 수와 수신 날짜만 이 기기에 저장됩니다. 자동으로 전송하지 않습니다."],
        "nl": ["Opnieuw proberen", "Filters wissen", "VEKAID is gratis in deze versie. Er worden geen abonnementen aangeboden.", "Diagnostiek op dit apparaat", "Ontvangen crashrapporten", "Geen rapport ontvangen. Dit bewijst niet dat er geen crash is geweest.", "Alleen het aantal ontvangen crashrapporten en de ontvangstdatum worden op dit apparaat bewaard. Niets wordt automatisch verzonden."],
        "pt": ["Tentar novamente", "Limpar filtros", "VEKAID é gratuito nesta versão. Não são oferecidas assinaturas.", "Diagnóstico neste dispositivo", "Relatórios de falhas recebidos", "Nenhum relatório recebido. Isso não prova que não houve falhas.", "Apenas o número de relatórios de falhas recebidos e a data de receção são guardados neste dispositivo. Nada é enviado automaticamente."],
        "ru": ["Повторить", "Сбросить фильтры", "В этой версии VEKAID бесплатен. Подписки не предлагаются.", "Диагностика на устройстве", "Полученные отчёты о сбоях", "Отчётов нет. Это не доказывает отсутствие сбоев.", "На устройстве хранятся только число полученных отчётов о сбоях и дата получения. Ничего не отправляется автоматически."],
        "tr": ["Tekrar dene", "Filtreleri temizle", "VEKAID bu sürümde ücretsizdir. Abonelik sunulmaz.", "Cihaz içi tanılama", "Alınan çökme raporları", "Rapor alınmadı. Bu, çökme olmadığını kanıtlamaz.", "Yalnızca alınan çökme raporlarının sayısı ve alınma tarihi cihazda saklanır. Hiçbir şey otomatik gönderilmez."],
        "vi": ["Thử lại", "Xóa bộ lọc", "VEKAID miễn phí trong phiên bản này. Không cung cấp gói đăng ký.", "Chẩn đoán trên thiết bị", "Báo cáo sự cố đã nhận", "Chưa nhận báo cáo nào. Điều này không chứng minh rằng không có sự cố.", "Chỉ lưu số báo cáo sự cố đã nhận và ngày nhận trên thiết bị này. Không tự động gửi dữ liệu."],
        "zh-Hans": ["重试", "清除筛选", "此版本的 VEKAID 免费使用，不提供订阅。", "设备端诊断", "收到的崩溃报告", "尚未收到报告。这不能证明没有发生崩溃。", "仅在此设备上保存收到的崩溃报告数量及接收日期，不会自动发送任何内容。"],
    ]
}
