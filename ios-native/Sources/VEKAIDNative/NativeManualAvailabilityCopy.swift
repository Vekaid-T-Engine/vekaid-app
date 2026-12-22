/// Historical report presentation only. This view does not read live usage or derive status from reset time.
enum NativeManualAvailabilityCopy {
    enum Key: Int, CaseIterable {
        case introduction, importWeb, invalid, storageError, exported, clear, noReport, selected
        case save, cancel, services, observed, reset, title, unknown, available, cooldown, unavailable
    }

    static var supportedLocales: Set<String> { Set(labels.keys) }

    static func text(_ key: Key, _ language: NativeShellLocale) -> String {
        (labels[language.identifier] ?? labels["en"]!)[key.rawValue]
    }

    static func status(_ value: NativeManualAvailability.Status, _ language: NativeShellLocale) -> String {
        switch value {
        case .unknown: return text(.unknown, language)
        case .available: return text(.available, language)
        case .cooldown: return text(.cooldown, language)
        case .unavailable: return text(.unavailable, language)
        }
    }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = labels[locale] else { return false }
        return row.count == Key.allCases.count && row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": [
            "Suivi manuel historique. Aucun quota réel consulté. Une heure de reprise ne confirme pas la disponibilité.", "Importer le suivi Web", "Export invalide ou non plus récent. Le rapport affiché n’a pas changé.",
            "Impossible d’accéder au rapport local. Aucune modification enregistrée.", "Exporté le", "Effacer la copie locale",
            "Aucun rapport chargé.", "Export sélectionné", "Enregistrer sur cet iPhone",
            "Annuler l’import", "Sept services", "Observé le",
            "Reprise à confirmer (heure Web sans fuseau)", "Disponibilité IA", "Non vérifié",
            "Disponible au moment déclaré", "Cooldown déclaré", "Indisponibilité déclarée"
        ],
        "en": [
            "Historical manual reports. No live quotas checked. A reset estimate is not proof of availability.", "Import Web availability report", "Invalid or not newer. The displayed report has not changed.",
            "Local report unavailable. No changes were saved.", "Exported on", "Delete local copy",
            "No report loaded.", "Selected export", "Save on this iPhone",
            "Cancel import", "Seven services", "Observed on",
            "Reset to confirm (Web local time, no zone)", "AI availability", "Unverified",
            "Available when reported", "Cooldown reported", "Unavailability reported"
        ],
        "ar": [
            "هذه تقارير يدوية سابقة. لم يتم التحقق من الحصص مباشرةً. وقت الاستئناف التقديري لا يؤكد التوفّر.", "استيراد تقرير التوفّر من الويب", "التصدير غير صالح أو ليس أحدث. لم يتغيّر التقرير المعروض.",
            "التقرير المحلي غير متاح. لم تُحفظ أي تغييرات.", "تاريخ التصدير", "حذف النسخة المحلية",
            "لم يُحمّل أي تقرير.", "التصدير المحدد", "الحفظ على هذا الآيفون",
            "إلغاء الاستيراد", "سبع خدمات", "تاريخ الرصد",
            "وقت الاستئناف غير مؤكّد (توقيت الويب المحلي بلا منطقة زمنية)", "توفّر الذكاء الاصطناعي", "لم يتم التحقق",
            "متاح وقت الإبلاغ", "تم الإبلاغ عن فترة انتظار", "تم الإبلاغ عن عدم التوفّر"
        ],
        "de": [
            "Historische manuelle Berichte. Keine Live-Kontingente abgefragt. Eine geschätzte Rücksetzzeit belegt keine Verfügbarkeit.", "Verfügbarkeitsbericht aus dem Web importieren", "Der Export ist ungültig oder nicht neuer. Der angezeigte Bericht bleibt unverändert.",
            "Lokaler Bericht nicht verfügbar. Es wurden keine Änderungen gespeichert.", "Exportiert am", "Lokale Kopie löschen",
            "Kein Bericht geladen.", "Ausgewählter Export", "Auf diesem iPhone speichern",
            "Import abbrechen", "Sieben Dienste", "Erfasst am",
            "Rücksetzung zu bestätigen (Web-Ortszeit ohne Zeitzone)", "KI-Verfügbarkeit", "Nicht geprüft",
            "Zum gemeldeten Zeitpunkt verfügbar", "Wartezeit gemeldet", "Nichtverfügbarkeit gemeldet"
        ],
        "es": [
            "Informes históricos manuales. No se consultaron cuotas en tiempo real. Una hora estimada de reinicio no confirma la disponibilidad.", "Importar informe de disponibilidad de la web", "La exportación no es válida o no es más reciente. El informe mostrado no ha cambiado.",
            "El informe local no está disponible. No se guardaron cambios.", "Exportado el", "Eliminar copia local",
            "No hay ningún informe cargado.", "Exportación seleccionada", "Guardar en este iPhone",
            "Cancelar importación", "Siete servicios", "Observado el",
            "Reinicio pendiente de confirmar (hora local de la web, sin zona horaria)", "Disponibilidad de IA", "No verificado",
            "Disponible en el momento indicado", "Tiempo de espera notificado", "Indisponibilidad notificada"
        ],
        "hi": [
            "ये पुरानी रिपोर्टें हाथ से दर्ज की गई थीं। लाइव कोटा नहीं जाँचा गया। रीसेट का अनुमान उपलब्धता की पुष्टि नहीं करता।", "वेब की उपलब्धता रिपोर्ट इंपोर्ट करें", "एक्सपोर्ट अमान्य है या इससे नया नहीं है। दिखाई जा रही रिपोर्ट नहीं बदली।",
            "स्थानीय रिपोर्ट उपलब्ध नहीं है। कोई बदलाव नहीं सहेजा गया।", "एक्सपोर्ट की तारीख", "स्थानीय प्रति हटाएँ",
            "कोई रिपोर्ट लोड नहीं हुई।", "चुना गया एक्सपोर्ट", "इस iPhone पर सहेजें",
            "इंपोर्ट रद्द करें", "सात सेवाएँ", "अवलोकन की तारीख",
            "रीसेट की पुष्टि बाकी (वेब का स्थानीय समय, समय क्षेत्र नहीं)", "AI की उपलब्धता", "सत्यापित नहीं",
            "रिपोर्ट के समय उपलब्ध", "प्रतीक्षा अवधि रिपोर्ट की गई", "अनुपलब्धता रिपोर्ट की गई"
        ],
        "id": [
            "Laporan manual historis. Kuota langsung tidak diperiksa. Perkiraan waktu reset bukan bukti ketersediaan.", "Impor laporan ketersediaan dari Web", "Ekspor tidak valid atau tidak lebih baru. Laporan yang ditampilkan tidak berubah.",
            "Laporan lokal tidak tersedia. Tidak ada perubahan yang disimpan.", "Diekspor pada", "Hapus salinan lokal",
            "Belum ada laporan yang dimuat.", "Ekspor yang dipilih", "Simpan di iPhone ini",
            "Batalkan impor", "Tujuh layanan", "Diamati pada",
            "Waktu reset perlu dikonfirmasi (waktu lokal Web tanpa zona)", "Ketersediaan AI", "Belum diverifikasi",
            "Tersedia saat dilaporkan", "Masa tunggu dilaporkan", "Ketidaktersediaan dilaporkan"
        ],
        "it": [
            "Rapporti storici compilati manualmente. Le quote in tempo reale non sono state controllate. L’ora stimata di ripristino non conferma la disponibilità.", "Importa il report di disponibilità dal Web", "L’esportazione non è valida o non è più recente. Il report mostrato non è cambiato.",
            "Report locale non disponibile. Nessuna modifica salvata.", "Esportato il", "Elimina la copia locale",
            "Nessun report caricato.", "Esportazione selezionata", "Salva su questo iPhone",
            "Annulla l’importazione", "Sette servizi", "Osservato il",
            "Ripristino da confermare (ora locale del Web, senza fuso)", "Disponibilità IA", "Non verificato",
            "Disponibile al momento segnalato", "Periodo di attesa segnalato", "Indisponibilità segnalata"
        ],
        "ja": [
            "手動で記録された過去のレポートです。最新の利用枠は確認していません。解除予定時刻は利用可能になったことを示しません。", "Web 版の稼働状況レポートを読み込む", "無効な書き出し、または表示中のレポートより新しくありません。表示は変更されていません。",
            "端末内のレポートを利用できません。変更は保存されませんでした。", "書き出し日時", "ローカルコピーを削除",
            "読み込まれたレポートはありません。", "選択した書き出し", "この iPhone に保存",
            "読み込みをキャンセル", "7 つのサービス", "観測日時",
            "解除時刻は要確認（Web の現地時刻、タイムゾーンなし）", "AI の稼働状況", "未確認",
            "報告時点では利用可能", "待機時間の報告あり", "利用不可の報告あり"
        ],
        "ko": [
            "과거에 수동 기록한 보고서입니다. 실시간 사용량 한도를 확인하지 않았습니다. 예상 초기화 시각은 이용 가능 여부를 입증하지 않습니다.", "웹 이용 가능 여부 보고서 가져오기", "내보낸 파일이 유효하지 않거나 더 최근 파일이 아닙니다. 표시된 보고서는 변경되지 않았습니다.",
            "로컬 보고서를 사용할 수 없습니다. 변경 사항이 저장되지 않았습니다.", "내보낸 시각", "로컬 사본 삭제",
            "불러온 보고서가 없습니다.", "선택한 내보내기 파일", "이 iPhone에 저장",
            "가져오기 취소", "서비스 7개", "관측 시각",
            "초기화 시각 확인 필요(웹 현지 시각, 시간대 없음)", "AI 이용 가능 여부", "미확인",
            "보고 당시 이용 가능", "대기 시간 보고됨", "이용 불가 보고됨"
        ],
        "nl": [
            "Handmatige historische meldingen. Livequota zijn niet gecontroleerd. Een geschatte resettijd bewijst geen beschikbaarheid.", "Webrapport over beschikbaarheid importeren", "De export is ongeldig of niet nieuwer. Het weergegeven rapport is niet gewijzigd.",
            "Lokaal rapport niet beschikbaar. Er zijn geen wijzigingen opgeslagen.", "Geëxporteerd op", "Lokale kopie verwijderen",
            "Geen rapport geladen.", "Geselecteerde export", "Bewaar op deze iPhone",
            "Import annuleren", "Zeven diensten", "Waargenomen op",
            "Resettijd nog te bevestigen (lokale webtijd, geen tijdzone)", "AI-beschikbaarheid", "Niet geverifieerd",
            "Beschikbaar op het gemelde moment", "Wachttijd gemeld", "Onbeschikbaarheid gemeld"
        ],
        "pt": [
            "Relatórios históricos manuais. Não foram consultadas quotas em tempo real. A hora de reposição estimada não confirma a disponibilidade.", "Importar o relatório de disponibilidade da Web", "A exportação é inválida ou não é mais recente. O relatório apresentado não foi alterado.",
            "Relatório local indisponível. Nenhuma alteração foi guardada.", "Exportado em", "Apagar a cópia local",
            "Nenhum relatório carregado.", "Exportação selecionada", "Guardar neste iPhone",
            "Cancelar importação", "Sete serviços", "Observado em",
            "Reposição por confirmar (hora local da Web, sem fuso)", "Disponibilidade de IA", "Não verificado",
            "Disponível no momento indicado", "Tempo de espera reportado", "Indisponibilidade reportada"
        ],
        "ru": [
            "Исторические отчёты, заполненные вручную. Текущие квоты не проверялись. Ожидаемое время сброса не подтверждает доступность.", "Импортировать отчёт о доступности из веб-версии", "Экспорт недействителен или не новее. Текущий отчёт не изменён.",
            "Локальный отчёт недоступен. Изменения не сохранены.", "Дата экспорта", "Удалить локальную копию",
            "Нет загруженного отчёта.", "Выбранный экспорт", "Сохранить на этом iPhone",
            "Отменить импорт", "Семь сервисов", "Дата наблюдения",
            "Время сброса требует подтверждения (локальное время веб-версии без часового пояса)", "Доступность ИИ", "Не проверено",
            "Доступно на момент сообщения", "Сообщалось о периоде ожидания", "Сообщалось о недоступности"
        ],
        "tr": [
            "Geçmişe ait, elle hazırlanmış raporlar. Canlı kotalar kontrol edilmedi. Tahmini yenilenme saati kullanılabilirliği kanıtlamaz.", "Web kullanılabilirlik raporunu içe aktar", "Dışa aktarma geçersiz veya daha yeni değil. Görüntülenen rapor değişmedi.",
            "Yerel rapor kullanılamıyor. Değişiklik kaydedilmedi.", "Dışa aktarılma tarihi", "Yerel kopyayı sil",
            "Rapor yüklenmedi.", "Seçilen dışa aktarma", "Bu iPhone’a kaydet",
            "İçe aktarmayı iptal et", "Yedi hizmet", "Gözlem tarihi",
            "Yenilenme saati doğrulanmalı (Web yerel saati, saat dilimi yok)", "Yapay zekâ kullanılabilirliği", "Doğrulanmadı",
            "Bildirildiği anda kullanılabilir", "Bekleme süresi bildirildi", "Kullanılamadığı bildirildi"
        ],
        "vi": [
            "Báo cáo lịch sử ghi thủ công. Không kiểm tra hạn mức theo thời gian thực. Giờ đặt lại ước tính không xác nhận dịch vụ đã khả dụng.", "Nhập báo cáo khả dụng từ web", "Bản xuất không hợp lệ hoặc không mới hơn. Báo cáo đang hiển thị không thay đổi.",
            "Không thể mở báo cáo cục bộ. Không lưu thay đổi nào.", "Đã xuất vào", "Xóa bản sao cục bộ",
            "Chưa tải báo cáo nào.", "Bản xuất đã chọn", "Lưu trên iPhone này",
            "Hủy nhập", "Bảy dịch vụ", "Thời điểm quan sát",
            "Cần xác nhận giờ đặt lại (giờ địa phương trên web, không có múi giờ)", "Khả năng sử dụng AI", "Chưa xác minh",
            "Khả dụng vào thời điểm báo cáo", "Đã báo cáo thời gian chờ", "Đã báo cáo không khả dụng"
        ],
        "zh-Hans": [
            "手动记录的历史报告。未查询实时配额，预计重置时间不能证明服务可用。", "从网页版导入可用性报告", "导出文件无效或不是更新版本，当前显示的报告未更改。",
            "本机报告不可用，未保存任何更改。", "导出时间", "删除本机副本",
            "尚未加载报告。", "选定的导出文件", "保存在此 iPhone 上",
            "取消导入", "七项服务", "观察时间",
            "重置时间待确认（网页本地时间，无时区）", "AI 服务可用性", "未经验证",
            "报告时可用", "报告有等待期", "报告为不可用"
        ],
    ]
}
