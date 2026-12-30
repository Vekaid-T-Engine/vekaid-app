import Foundation

/// Localized presentation only. Stable check identifiers and persisted titles stay in NativeReleaseChecklist.
enum NativeReleaseCopy {
    enum Key: Int, CaseIterable {
        case steps, introduction, importWeb, checklist, importPreview, addChecks, close
        case toAdd, kept, imported, failure, studioSection, imageDetail, videoDetail
        case shortformDetail, voiceName, voiceDetail
    }

    static func text(_ key: Key, language: NativeShellLocale) -> String {
        (labels[language.identifier] ?? labels["en"]!)[key.rawValue]
    }

    static func preview(added: Int, kept: Int, language: NativeShellLocale) -> String {
        let addedText = added.formatted(.number.locale(language.locale))
        let keptText = kept.formatted(.number.locale(language.locale))
        switch language.identifier {
        case "fr": return "\(addedText) à ajouter, \(keptText) conservée(s)."
        case "en": return "\(addedText) to add, \(keptText) kept."
        default:
            let a = language.isRightToLeft ? NativeLocalizedCount.isolated(added, locale: language.locale) : addedText
            let k = language.isRightToLeft ? NativeLocalizedCount.isolated(kept, locale: language.locale) : keptText
            return "\(text(.toAdd, language: language)): \(a)\n\(text(.kept, language: language)): \(k)"
        }
    }

    static func check(_ entry: NativeReleaseCheck, language: NativeShellLocale) -> (title: String, detail: String) {
        if language.identifier == "fr" {
            let copy = entry.copy(french: true)
            switch entry {
            case .build: return ("Compilation et tests", copy.detail)
            case .title: return ("Titre et description de la page", copy.detail)
            case .canonical: return ("Adresse canonique et aperçu social", copy.detail)
            default: return copy
            }
        }
        guard let rows = translatedChecks[language.identifier],
              let index = NativeReleaseCheck.allCases.firstIndex(of: entry) else {
            return entry.copy(french: language.identifier == "fr")
        }
        let row = rows[index]
        return (row[0], row[1])
    }

    static func isComplete(_ identifier: String) -> Bool {
        guard let ui = labels[identifier], ui.count == Key.allCases.count,
              ui.allSatisfy({ !$0.isEmpty }) else { return false }
        if identifier == "fr" || identifier == "en" { return true }
        guard let rows = translatedChecks[identifier] else { return false }
        return rows.count == NativeReleaseCheck.allCases.count &&
            rows.allSatisfy { $0.count == 2 && $0.allSatisfy { !$0.isEmpty } }
    }

    private static let labels: [String: [String]] = [
        "fr": [
            "Construire → Tester → Sécuriser → Déployer → Faire découvrir → Prouver", "Consigne tes résultats par projet et par version. Les contrôles externes restent manuels.", "Importer les contrôles du Web",
            "Checklist de livraison", "Aperçu de l’import", "Ajouter les vérifications",
            "Fermer", "À ajouter", "Conservées",
            "Import terminé ; la checklist locale reste prioritaire.", "Opération impossible. Aucune vérification enregistrée n’a été modifiée.", "Création visuelle & média",
            "Briefs, références, variantes, retouche et QA visuel.", "Préparation et traitement technique vidéo.", "Script, storyboard, direction créative.",
            "Voix & audio", "Voix, narration et assets sonores."
        ],
        "en": [
            "Build → Test → Secure → Deploy → Discover → Prove", "Manual checklist on this device. Verify external services before marking them done.", "Import Web checklist",
            "Release checklist", "Import preview", "Add checks",
            "Close", "To add", "Kept",
            "Import complete; existing local checks were kept.", "Could not finish. No saved checks were changed.", "Visual and media projects",
            "Briefs, references, variants, retouching and visual QA.", "Video preparation and processing.", "Scripts, storyboards and creative direction.",
            "Voice and audio", "Voice, narration and sound assets."
        ],
        "ar": [
            "البناء ثم الاختبار والتأمين والنشر وتحسين الظهور وتوثيق الأدلة", "قائمة يدوية على هذا الجهاز. تحقّق من الخدمات الخارجية قبل تعليم البنود كمكتملة.", "استيراد قائمة التحقق من الويب",
            "قائمة التحقق من الإصدار", "معاينة الاستيراد", "إضافة بنود التحقق",
            "إغلاق", "للإضافة", "محفوظة",
            "اكتمل الاستيراد مع الاحتفاظ ببنود التحقق المحلية.", "تعذّر إتمام العملية. لم تتغيّر بنود التحقق المحفوظة.", "مشروعات التصميم المرئي والوسائط",
            "موجزات ومراجع ونسخ بديلة وتنقيح ومراجعة الجودة البصرية.", "إعداد الفيديو ومعالجته تقنيًا.", "النصوص واللوحات القصصية والتوجيه الإبداعي.",
            "الصوت والتعليق", "الأصوات والتعليق الصوتي والمواد الصوتية."
        ],
        "de": [
            "Build → Test → Absichern → Bereitstellen → Auffindbarkeit → Nachweis", "Manuelle Checkliste auf diesem Gerät. Prüfe externe Dienste, bevor du Punkte abhakst.", "Checkliste aus dem Web importieren",
            "Checkliste für die Auslieferung", "Importvorschau", "Prüfpunkte hinzufügen",
            "Schließen", "Hinzuzufügen", "Beibehalten",
            "Import abgeschlossen. Vorhandene lokale Prüfpunkte bleiben erhalten.", "Vorgang fehlgeschlagen. Keine gespeicherten Prüfpunkte wurden geändert.", "Design- und Medienprojekte",
            "Briefings, Referenzen, Varianten, Retusche und visuelle Qualitätsprüfung.", "Vorbereitung und technische Bearbeitung von Videos.", "Drehbücher, Storyboards und kreative Leitung.",
            "Stimme und Audio", "Stimme, Erzählung und Audiomaterial."
        ],
        "es": [
            "Compilar → Probar → Proteger → Desplegar → Facilitar el descubrimiento → Documentar", "Lista manual de este dispositivo. Verifica los servicios externos antes de marcarlos como completados.", "Importar lista de la web",
            "Lista de verificación de lanzamiento", "Vista previa de la importación", "Añadir comprobaciones",
            "Cerrar", "Por añadir", "Conservadas",
            "Importación terminada. Se conservaron las comprobaciones locales existentes.", "No se pudo completar la operación. No se modificaron las comprobaciones guardadas.", "Proyectos visuales y de medios",
            "Briefs, referencias, variantes, retoque y control visual de calidad.", "Preparación y procesamiento técnico de vídeo.", "Guiones, guiones gráficos y dirección creativa.",
            "Voz y audio", "Voz, narración y recursos de audio."
        ],
        "hi": [
            "बिल्ड → परीक्षण → सुरक्षा → परिनियोजन → खोज में उपलब्धता → प्रमाण", "इस डिवाइस की मैन्युअल चेकलिस्ट। पूरा चिह्नित करने से पहले बाहरी सेवाएँ जाँचें।", "वेब चेकलिस्ट इंपोर्ट करें",
            "रिलीज़ चेकलिस्ट", "इंपोर्ट का पूर्वावलोकन", "जाँचें जोड़ें",
            "बंद करें", "जोड़ने के लिए", "बरकरार",
            "इंपोर्ट पूरा हुआ। मौजूदा स्थानीय जाँचें बरकरार हैं।", "काम पूरा नहीं हो सका। सहेजी हुई जाँचें नहीं बदलीं।", "विज़ुअल और मीडिया प्रोजेक्ट",
            "ब्रीफ़, संदर्भ, वैरिएंट, रीटचिंग और विज़ुअल गुणवत्ता की जाँच।", "वीडियो की तैयारी और तकनीकी प्रोसेसिंग।", "स्क्रिप्ट, स्टोरीबोर्ड और रचनात्मक दिशा।",
            "आवाज़ और ऑडियो", "आवाज़, नैरेशन और ऑडियो सामग्री।"
        ],
        "id": [
            "Build → Uji → Amankan → Terapkan → Tingkatkan keterlihatan → Dokumentasikan", "Daftar periksa manual di perangkat ini. Periksa layanan eksternal sebelum menandainya selesai.", "Impor daftar periksa Web",
            "Daftar periksa rilis", "Pratinjau impor", "Tambahkan pemeriksaan",
            "Tutup", "Akan ditambahkan", "Dipertahankan",
            "Impor selesai. Pemeriksaan lokal yang sudah ada dipertahankan.", "Tidak dapat diselesaikan. Pemeriksaan yang tersimpan tidak berubah.", "Proyek visual dan media",
            "Brief, referensi, varian, penyuntingan gambar, dan pemeriksaan mutu visual.", "Persiapan dan pemrosesan teknis video.", "Naskah, storyboard, dan arahan kreatif.",
            "Suara dan audio", "Suara, narasi, dan aset audio."
        ],
        "it": [
            "Compila → Testa → Proteggi → Distribuisci → Rendi visibile → Documenta", "Checklist manuale su questo dispositivo. Verifica i servizi esterni prima di segnare le attività come completate.", "Importa la checklist dal Web",
            "Checklist di rilascio", "Anteprima dell’importazione", "Aggiungi verifiche",
            "Chiudi", "Da aggiungere", "Mantenute",
            "Importazione completata. Le verifiche locali esistenti sono state conservate.", "Operazione non riuscita. Nessuna verifica salvata è stata modificata.", "Progetti visivi e multimediali",
            "Brief, riferimenti, varianti, ritocco e controllo della qualità visiva.", "Preparazione ed elaborazione tecnica video.", "Sceneggiature, storyboard e direzione creativa.",
            "Voce e audio", "Voce, narrazione e risorse audio."
        ],
        "ja": [
            "ビルド → テスト → 保護 → デプロイ → 発見性 → 証跡", "この端末の手動チェックリストです。完了にする前に外部サービスを確認してください。", "Web 版のチェックリストを読み込む",
            "リリースチェックリスト", "読み込みプレビュー", "確認項目を追加",
            "閉じる", "追加", "保持",
            "読み込みが完了しました。既存のローカル項目は保持されました。", "操作を完了できませんでした。保存済みの項目は変更されていません。", "ビジュアル・メディア制作",
            "制作要件、参考資料、バリエーション、画像修整、ビジュアルの品質確認。", "動画の準備と技術的な処理。", "脚本、絵コンテ、クリエイティブディレクション。",
            "音声・オーディオ", "音声、ナレーション、オーディオ素材。"
        ],
        "ko": [
            "빌드 → 테스트 → 보안 → 배포 → 검색 노출 → 증빙", "이 기기에서 관리하는 수동 체크리스트입니다. 완료로 표시하기 전에 외부 서비스를 확인하세요.", "웹 체크리스트 가져오기",
            "릴리스 체크리스트", "가져오기 미리보기", "점검 항목 추가",
            "닫기", "추가", "유지",
            "가져오기를 완료했습니다. 기존 로컬 점검 항목은 유지되었습니다.", "작업을 완료하지 못했습니다. 저장된 점검 항목은 변경되지 않았습니다.", "비주얼 및 미디어 프로젝트",
            "제작 브리프, 참고 자료, 시안, 보정 및 시각 품질 점검.", "영상 준비와 기술적 처리.", "대본, 스토리보드, 크리에이티브 디렉션.",
            "음성 및 오디오", "음성, 내레이션, 오디오 소스."
        ],
        "nl": [
            "Bouwen → Testen → Beveiligen → Uitrollen → Vindbaar maken → Bewijzen", "Handmatige checklist op dit apparaat. Controleer externe diensten voordat je iets afvinkt.", "Webchecklist importeren",
            "Releasechecklist", "Importvoorbeeld", "Controles toevoegen",
            "Sluiten", "Toe te voegen", "Behouden",
            "Import voltooid. Bestaande lokale controles zijn behouden.", "Bewerking mislukt. Geen opgeslagen controles gewijzigd.", "Visuele en mediaprojecten",
            "Briefings, referenties, varianten, retouche en visuele kwaliteitscontrole.", "Videovoorbereiding en technische verwerking.", "Scripts, storyboards en creatieve regie.",
            "Stem en audio", "Stem, gesproken tekst en audiomateriaal."
        ],
        "pt": [
            "Compilar → Testar → Proteger → Implementar → Melhorar a descoberta → Documentar", "Lista manual neste dispositivo. Verifique os serviços externos antes de marcar como concluído.", "Importar lista de verificação da Web",
            "Lista de verificação de lançamento", "Pré-visualização da importação", "Adicionar verificações",
            "Fechar", "A adicionar", "Conservadas",
            "Importação concluída. As verificações locais existentes foram conservadas.", "Não foi possível concluir. Nenhuma verificação guardada foi alterada.", "Projetos visuais e multimédia",
            "Briefings, referências, variantes, retoque e controlo de qualidade visual.", "Preparação e processamento técnico de vídeo.", "Guiões, storyboards e direção criativa.",
            "Voz e áudio", "Voz, narração e recursos sonoros."
        ],
        "ru": [
            "Собрать → Проверить → Защитить → Развернуть → Сделать заметным → Подтвердить", "Ручной список на этом устройстве. Проверьте внешние сервисы, прежде чем отмечать пункты выполненными.", "Импортировать список из веб-версии",
            "Проверки перед выпуском", "Предпросмотр импорта", "Добавить проверки",
            "Закрыть", "К добавлению", "Сохранено",
            "Импорт завершён. Существующие локальные проверки сохранены.", "Не удалось завершить операцию. Сохранённые проверки не изменились.", "Визуальные и медиапроекты",
            "Брифы, референсы, варианты, ретушь и визуальный контроль качества.", "Подготовка и техническая обработка видео.", "Сценарии, раскадровки и творческое руководство.",
            "Голос и звук", "Голос, закадровая речь и аудиоматериалы."
        ],
        "tr": [
            "Derle → Test et → Güvenli kıl → Dağıt → Keşfedilebilir kıl → Belgele", "Bu aygıttaki elle yönetilen liste. Tamamlandı olarak işaretlemeden önce dış hizmetleri doğrulayın.", "Web kontrol listesini içe aktar",
            "Sürüm kontrol listesi", "İçe aktarma önizlemesi", "Kontrolleri ekle",
            "Kapat", "Eklenecek", "Korunan",
            "İçe aktarma tamamlandı. Mevcut yerel kontroller korundu.", "İşlem tamamlanamadı. Kayıtlı kontroller değiştirilmedi.", "Görsel ve medya projeleri",
            "Ön bilgiler, referanslar, seçenekler, rötuş ve görsel kalite kontrolü.", "Video hazırlığı ve teknik işleme.", "Senaryolar, hikâye panoları ve yaratıcı yönetim.",
            "Ses ve anlatım", "Ses, anlatım ve sesli içerikler."
        ],
        "vi": [
            "Dựng bản → Kiểm thử → Bảo mật → Triển khai → Tăng khả năng tìm thấy → Ghi bằng chứng", "Danh sách kiểm tra thủ công trên thiết bị này. Hãy xác minh dịch vụ bên ngoài trước khi đánh dấu hoàn tất.", "Nhập danh sách kiểm tra từ web",
            "Danh sách kiểm tra phát hành", "Xem trước nội dung nhập", "Thêm mục kiểm tra",
            "Đóng", "Sẽ thêm", "Đã giữ lại",
            "Nhập xong. Các mục kiểm tra cục bộ hiện có được giữ lại.", "Không thể hoàn tất. Các mục kiểm tra đã lưu không bị thay đổi.", "Dự án hình ảnh và truyền thông",
            "Đề bài, tài liệu tham khảo, phiên bản, chỉnh sửa và kiểm tra chất lượng hình ảnh.", "Chuẩn bị và xử lý kỹ thuật video.", "Kịch bản, phân cảnh và định hướng sáng tạo.",
            "Giọng nói và âm thanh", "Giọng nói, lời dẫn và tài nguyên âm thanh."
        ],
        "zh-Hans": [
            "构建 → 测试 → 安全加固 → 部署 → 提升可发现性 → 留存凭证", "这是本设备上的手动检查清单。请先核实外部服务，再勾选完成。", "从网页版导入检查清单",
            "发布检查清单", "导入预览", "添加检查项",
            "关闭", "待添加", "已保留",
            "导入完成，现有本地检查项已保留。", "操作未完成，已保存的检查项未被修改。", "视觉和媒体项目",
            "创意简报、参考资料、方案、修图和视觉质量检查。", "视频准备与技术处理。", "脚本、分镜和创意指导。",
            "语音和音频", "语音、旁白和音频素材。"
        ],
    ]

    // Keep source order aligned with NativeReleaseCheck.allCases; the order is enforced by tests.
    private static let translatedChecks: [String: [[String]]] = [
        "ar": [
            ["البناء والاختبارات", "شغّل المشروع واختبر الوظائف الأساسية ووثّق الأعطال المعروفة."],
            ["الأمان", "تحقّق من عدم كشف الأسرار وراجع الاستيراد والتبعيات والأذونات."],
            ["النشر", "تأكّد من أن الإصدار العام يطابق الالتزام المطلوب ويعمل على الهاتف."],
            ["العنوان والوصف التعريفي", "تحقّق من عناوين وأوصاف الصفحات العامة المهمة."],
            ["الرابط الأساسي وOpen Graph", "تحقّق من الرابط الأساسي ومعاينة المشاركة."],
            ["robots.txt", "تحقّق من الفهرسة المقصودة؛ هذا الملف لا يحمي البيانات الخاصة."],
            ["sitemap.xml", "أدرج الصفحات العامة المهمة في خريطة الموقع."],
            ["بنية H1/H2", "تحقّق من ترتيب العناوين ومن وجود عنوان H1 رئيسي واحد لكل صفحة."],
            ["إمكانية الوصول على الهاتف", "اختبر اللمس والتباين والتسميات والتركيز."],
            ["الأداء", "تحقّق من حجم الصور والبرامج النصية ووقت التحميل والاستجابة."],
            ["الروابط المعطّلة", "اختبر الروابط الداخلية والخارجية المهمة."],
            ["البيانات المنظّمة", "استخدم Schema.org فقط عندما تكون له فائدة فعلية."],
            ["Google Search Console", "تحقّق يدويًا من الملكية والفهرسة عند الحاجة."],
            ["أدلة التسليم", "سجّل الالتزام أو الرابط أو لقطات الشاشة أو نتائج الاختبارات."],
        ],
        "de": [
            ["Build und Tests", "Starte das Projekt, teste kritische Funktionen und dokumentiere bekannte Fehler."],
            ["Sicherheit", "Prüfe auf offengelegte Geheimnisse und überprüfe Importe, Abhängigkeiten und Berechtigungen."],
            ["Bereitstellung", "Prüfe, ob die öffentliche Version dem erwarteten Commit entspricht und mobil funktioniert."],
            ["Titel und Meta-Beschreibung", "Prüfe Titel und Beschreibungen wichtiger öffentlicher Seiten."],
            ["Kanonische URL und Open Graph", "Prüfe die kanonische URL und die Vorschau beim Teilen."],
            ["robots.txt", "Prüfe die gewünschte Indexierung; die Datei schützt keine privaten Daten."],
            ["sitemap.xml", "Nimm wichtige öffentliche Seiten in die Sitemap auf."],
            ["H1/H2-Struktur", "Prüfe die Überschriftenhierarchie und eine zentrale H1 je Seite."],
            ["Mobile Barrierefreiheit", "Prüfe Touch-Navigation, Kontrast, Beschriftungen und Fokus."],
            ["Leistung", "Prüfe Bild- und Skriptgröße, Ladezeit und Reaktionsfähigkeit."],
            ["Defekte Links", "Prüfe wichtige interne und externe Links."],
            ["Strukturierte Daten", "Nutze Schema.org nur bei tatsächlichem Nutzen."],
            ["Google Search Console", "Prüfe Inhaberschaft und Indexierung bei Bedarf manuell."],
            ["Auslieferungsnachweise", "Halte Commit, URL, Screenshots oder Testergebnisse fest."],
        ],
        "es": [
            ["Compilación y pruebas", "Inicia el proyecto, prueba las funciones críticas y documenta los fallos conocidos."],
            ["Seguridad", "Revisa si hay secretos expuestos y comprueba importaciones, dependencias y permisos."],
            ["Despliegue", "Comprueba que la versión pública corresponde al commit esperado y funciona en el móvil."],
            ["Título y metadescripción", "Revisa los títulos y las descripciones de las páginas públicas importantes."],
            ["URL canónica y Open Graph", "Revisa la URL canónica y la vista previa al compartir."],
            ["robots.txt", "Comprueba la indexación prevista; este archivo no protege datos privados."],
            ["sitemap.xml", "Incluye las páginas públicas importantes en el mapa del sitio."],
            ["Estructura H1/H2", "Comprueba la jerarquía y que cada página tenga un H1 principal."],
            ["Accesibilidad móvil", "Comprueba navegación táctil, contraste, etiquetas y foco."],
            ["Rendimiento", "Revisa el tamaño de imágenes y scripts, la carga y la respuesta."],
            ["Enlaces rotos", "Comprueba los enlaces internos y externos críticos."],
            ["Datos estructurados", "Usa Schema.org solo cuando aporte valor real."],
            ["Google Search Console", "Verifica manualmente la propiedad y la indexación cuando corresponda."],
            ["Pruebas de entrega", "Registra el commit, la URL, las capturas o los resultados de las pruebas."],
        ],
        "hi": [
            ["बिल्ड और परीक्षण", "प्रोजेक्ट चलाएँ, महत्वपूर्ण सुविधाएँ जाँचें और ज्ञात विफलताएँ दर्ज करें।"],
            ["सुरक्षा", "देखें कि गोपनीय जानकारी उजागर तो नहीं है; इंपोर्ट, निर्भरताएँ और अनुमतियाँ जाँचें।"],
            ["परिनियोजन", "पुष्टि करें कि सार्वजनिक संस्करण अपेक्षित कमिट से मेल खाता है और मोबाइल पर चलता है।"],
            ["शीर्षक और मेटा विवरण", "प्रमुख सार्वजनिक पृष्ठों के शीर्षक और विवरण जाँचें।"],
            ["कैनॉनिकल URL और Open Graph", "कैनॉनिकल URL और शेयर करने का पूर्वावलोकन जाँचें।"],
            ["robots.txt", "अपेक्षित इंडेक्सिंग जाँचें; यह फ़ाइल निजी डेटा की सुरक्षा नहीं करती।"],
            ["sitemap.xml", "महत्वपूर्ण सार्वजनिक पृष्ठ साइटमैप में शामिल करें।"],
            ["H1/H2 संरचना", "हेडिंग का क्रम और हर पृष्ठ पर एक मुख्य H1 जाँचें।"],
            ["मोबाइल सुगम्यता", "टच नेविगेशन, कंट्रास्ट, लेबल और फ़ोकस जाँचें।"],
            ["प्रदर्शन", "इमेज और स्क्रिप्ट का आकार, लोड समय और प्रतिक्रिया जाँचें।"],
            ["टूटे लिंक", "प्रमुख आंतरिक और बाहरी लिंक जाँचें।"],
            ["स्ट्रक्चर्ड डेटा", "Schema.org का उपयोग तभी करें जब उसका वास्तविक लाभ हो।"],
            ["Google Search Console", "जहाँ ज़रूरी हो, स्वामित्व और इंडेक्सिंग मैन्युअल रूप से जाँचें।"],
            ["डिलीवरी के प्रमाण", "कमिट, URL, स्क्रीनशॉट या परीक्षण परिणाम दर्ज करें।"],
        ],
        "id": [
            ["Build dan pengujian", "Jalankan proyek, uji fungsi penting, dan catat kegagalan yang diketahui."],
            ["Keamanan", "Periksa rahasia yang terekspos serta tinjau impor, dependensi, dan izin."],
            ["Penerapan", "Pastikan versi publik cocok dengan commit yang diharapkan dan berfungsi di ponsel."],
            ["Judul dan deskripsi meta", "Periksa judul dan deskripsi halaman publik yang penting."],
            ["URL kanonis dan Open Graph", "Periksa URL kanonis dan pratinjau berbagi."],
            ["robots.txt", "Periksa pengindeksan yang dimaksud; berkas ini tidak melindungi data pribadi."],
            ["sitemap.xml", "Sertakan halaman publik yang penting dalam peta situs."],
            ["Struktur H1/H2", "Periksa hierarki judul dan satu H1 utama per halaman."],
            ["Aksesibilitas seluler", "Periksa navigasi sentuh, kontras, label, dan fokus."],
            ["Performa", "Periksa ukuran gambar dan skrip, waktu muat, dan respons interaksi."],
            ["Tautan rusak", "Periksa tautan internal dan eksternal yang penting."],
            ["Data terstruktur", "Gunakan Schema.org hanya jika benar-benar bermanfaat."],
            ["Google Search Console", "Verifikasi kepemilikan dan pengindeksan secara manual jika relevan."],
            ["Bukti rilis", "Catat commit, URL, tangkapan layar, atau hasil pengujian."],
        ],
        "it": [
            ["Build e test", "Avvia il progetto, prova le funzioni critiche e documenta i problemi noti."],
            ["Sicurezza", "Controlla che non vi siano segreti esposti e rivedi importazioni, dipendenze e permessi."],
            ["Distribuzione", "Verifica che la versione pubblica corrisponda al commit previsto e funzioni su mobile."],
            ["Titolo e meta descrizione", "Controlla titoli e descrizioni delle pagine pubbliche importanti."],
            ["URL canonico e Open Graph", "Verifica l’URL canonico e l’anteprima di condivisione."],
            ["robots.txt", "Verifica l’indicizzazione prevista; il file non protegge i dati privati."],
            ["sitemap.xml", "Includi le pagine pubbliche importanti nella mappa del sito."],
            ["Struttura H1/H2", "Verifica la gerarchia e un solo H1 principale per pagina."],
            ["Accessibilità mobile", "Verifica navigazione touch, contrasto, etichette e focus."],
            ["Prestazioni", "Controlla il peso di immagini e script, i tempi di caricamento e la reattività."],
            ["Link non funzionanti", "Controlla i link interni ed esterni critici."],
            ["Dati strutturati", "Usa Schema.org solo quando offre un vantaggio effettivo."],
            ["Google Search Console", "Verifica manualmente proprietà e indicizzazione, se pertinenti."],
            ["Prove della consegna", "Registra commit, URL, schermate o risultati dei test."],
        ],
        "ja": [
            ["ビルドとテスト", "プロジェクトを起動し、主要機能をテストして既知の不具合を記録する。"],
            ["セキュリティ", "機密情報の露出がないか確認し、インポート、依存関係、権限を見直す。"],
            ["デプロイ", "公開版が想定のコミットと一致し、モバイルで動作することを確認する。"],
            ["タイトルとメタディスクリプション", "重要な公開ページのタイトルと説明を確認する。"],
            ["正規 URL と Open Graph", "正規 URL と共有時のプレビューを確認する。"],
            ["robots.txt", "想定どおりのインデックス設定か確認する。このファイルは非公開データを保護しない。"],
            ["sitemap.xml", "サイトマップに重要な公開ページを含める。"],
            ["H1/H2 の構造", "見出しの階層と、各ページに主となる H1 が一つあることを確認する。"],
            ["モバイルのアクセシビリティ", "タッチ操作、コントラスト、ラベル、フォーカスを確認する。"],
            ["パフォーマンス", "画像とスクリプトのサイズ、読み込み時間、応答性を確認する。"],
            ["リンク切れ", "重要な内部リンクと外部リンクを確認する。"],
            ["構造化データ", "実際に効果がある場合にのみ Schema.org を使う。"],
            ["Google Search Console", "必要に応じて所有権とインデックス登録を手動で確認する。"],
            ["納品の証跡", "コミット、URL、スクリーンショット、テスト結果などを記録する。"],
        ],
        "ko": [
            ["빌드 및 테스트", "프로젝트를 실행하고 핵심 기능을 테스트하며 알려진 오류를 기록합니다."],
            ["보안", "비밀 정보가 노출되지 않았는지 확인하고 가져오기, 종속성, 권한을 검토합니다."],
            ["배포", "공개 버전이 예상 커밋과 일치하고 모바일에서 동작하는지 확인합니다."],
            ["제목 및 메타 설명", "중요한 공개 페이지의 제목과 설명을 확인합니다."],
            ["대표 URL 및 Open Graph", "대표 URL과 공유 미리보기를 확인합니다."],
            ["robots.txt", "의도한 색인 설정인지 확인합니다. 이 파일은 비공개 데이터를 보호하지 않습니다."],
            ["sitemap.xml", "중요한 공개 페이지를 사이트맵에 포함합니다."],
            ["H1/H2 구조", "제목의 계층과 페이지마다 주요 H1이 하나인지 확인합니다."],
            ["모바일 접근성", "터치 탐색, 대비, 레이블과 초점을 확인합니다."],
            ["성능", "이미지와 스크립트 크기, 로딩 시간, 응답성을 확인합니다."],
            ["깨진 링크", "중요한 내부 및 외부 링크를 확인합니다."],
            ["구조화된 데이터", "실질적인 이점이 있을 때만 Schema.org를 사용합니다."],
            ["Google Search Console", "필요한 경우 소유권과 색인 상태를 직접 확인합니다."],
            ["릴리스 증빙", "커밋, URL, 화면 캡처 또는 테스트 결과를 기록합니다."],
        ],
        "nl": [
            ["Build en tests", "Start het project, test kritieke functies en documenteer bekende fouten."],
            ["Beveiliging", "Controleer op blootgestelde geheimen en beoordeel imports, afhankelijkheden en rechten."],
            ["Uitrol", "Controleer of de openbare versie met de verwachte commit overeenkomt en mobiel werkt."],
            ["Titel en metabeschrijving", "Controleer titels en beschrijvingen op belangrijke openbare pagina’s."],
            ["Canonieke URL en Open Graph", "Controleer de canonieke URL en het deelvoorbeeld."],
            ["robots.txt", "Controleer de beoogde indexering; dit bestand beschermt geen privégegevens."],
            ["sitemap.xml", "Neem belangrijke openbare pagina’s op in de sitemap."],
            ["H1/H2-structuur", "Controleer de koppenhiërarchie en één hoofd-H1 per pagina."],
            ["Mobiele toegankelijkheid", "Controleer aanraaknavigatie, contrast, labels en focus."],
            ["Prestaties", "Controleer de grootte van afbeeldingen en scripts, laadtijd en reactiesnelheid."],
            ["Gebroken links", "Controleer kritieke interne en externe links."],
            ["Gestructureerde gegevens", "Gebruik Schema.org alleen wanneer het echt iets toevoegt."],
            ["Google Search Console", "Verifieer eigendom en indexering handmatig waar relevant."],
            ["Opleverbewijs", "Noteer de commit, URL, schermafbeeldingen of testresultaten."],
        ],
        "pt": [
            ["Compilação e testes", "Inicie o projeto, teste as funções críticas e registe as falhas conhecidas."],
            ["Segurança", "Verifique se há segredos expostos e reveja importações, dependências e permissões."],
            ["Implementação", "Confirme que a versão pública corresponde ao commit esperado e funciona em dispositivos móveis."],
            ["Título e metadescrição", "Verifique os títulos e as descrições das páginas públicas importantes."],
            ["URL canónico e Open Graph", "Verifique o URL canónico e a pré-visualização da partilha."],
            ["robots.txt", "Verifique a indexação pretendida; este ficheiro não protege dados privados."],
            ["sitemap.xml", "Inclua as páginas públicas importantes no mapa do site."],
            ["Estrutura H1/H2", "Verifique a hierarquia dos cabeçalhos e um H1 principal por página."],
            ["Acessibilidade móvel", "Verifique navegação tátil, contraste, etiquetas e foco."],
            ["Desempenho", "Verifique o tamanho das imagens e dos scripts, o carregamento e a capacidade de resposta."],
            ["Ligações quebradas", "Verifique as ligações internas e externas críticas."],
            ["Dados estruturados", "Use Schema.org apenas quando trouxer um benefício real."],
            ["Google Search Console", "Verifique manualmente a propriedade e a indexação, se relevante."],
            ["Provas de entrega", "Registe o commit, URL, capturas de ecrã ou resultados dos testes."],
        ],
        "ru": [
            ["Сборка и тесты", "Запустите проект, проверьте критичные функции и зафиксируйте известные сбои."],
            ["Безопасность", "Проверьте, не раскрыты ли секреты, а также импорты, зависимости и разрешения."],
            ["Развёртывание", "Убедитесь, что публичная версия соответствует ожидаемому коммиту и работает на мобильных устройствах."],
            ["Заголовок и метаописание", "Проверьте заголовки и описания важных публичных страниц."],
            ["Канонический URL и Open Graph", "Проверьте канонический URL и предпросмотр при публикации ссылки."],
            ["robots.txt", "Проверьте настройки индексирования; этот файл не защищает закрытые данные."],
            ["sitemap.xml", "Включите важные публичные страницы в карту сайта."],
            ["Структура H1/H2", "Проверьте иерархию заголовков и наличие одного основного H1 на странице."],
            ["Мобильная доступность", "Проверьте сенсорное управление, контраст, подписи и фокус."],
            ["Производительность", "Проверьте размер изображений и скриптов, время загрузки и отклик."],
            ["Неработающие ссылки", "Проверьте важные внутренние и внешние ссылки."],
            ["Структурированные данные", "Используйте Schema.org, только если это действительно полезно."],
            ["Google Search Console", "При необходимости вручную проверьте права владельца и индексирование."],
            ["Подтверждения выпуска", "Зафиксируйте коммит, URL, скриншоты или результаты тестов."],
        ],
        "tr": [
            ["Derleme ve testler", "Projeyi çalıştırın, kritik işlevleri sınayın ve bilinen hataları belgeleyin."],
            ["Güvenlik", "Gizli bilgilerin açığa çıkmadığını ve içe aktarma, bağımlılık ile izinleri kontrol edin."],
            ["Dağıtım", "Yayımlanan sürümün beklenen commit ile eşleştiğini ve mobilde çalıştığını doğrulayın."],
            ["Başlık ve meta açıklama", "Önemli herkese açık sayfaların başlık ve açıklamalarını kontrol edin."],
            ["Kanonik URL ve Open Graph", "Kanonik URL’yi ve paylaşım önizlemesini kontrol edin."],
            ["robots.txt", "Hedeflenen dizine eklemeyi kontrol edin; bu dosya özel verileri korumaz."],
            ["sitemap.xml", "Önemli herkese açık sayfaları site haritasına ekleyin."],
            ["H1/H2 yapısı", "Başlık hiyerarşisini ve her sayfadaki tek ana H1’i kontrol edin."],
            ["Mobil erişilebilirlik", "Dokunmatik gezinme, kontrast, etiketler ve odağı kontrol edin."],
            ["Performans", "Görsel ve betik boyutlarını, yükleme süresini ve yanıt hızını kontrol edin."],
            ["Bozuk bağlantılar", "Kritik iç ve dış bağlantıları kontrol edin."],
            ["Yapılandırılmış veriler", "Schema.org’u yalnızca gerçek fayda sağladığında kullanın."],
            ["Google Search Console", "Gerektiğinde sahipliği ve dizine eklemeyi elle doğrulayın."],
            ["Teslimat kanıtları", "Commit, URL, ekran görüntüleri veya test sonuçlarını kaydedin."],
        ],
        "vi": [
            ["Bản dựng và kiểm thử", "Chạy dự án, kiểm thử chức năng thiết yếu và ghi lại lỗi đã biết."],
            ["Bảo mật", "Kiểm tra xem có lộ bí mật không và rà soát phần nhập dữ liệu, phần phụ thuộc và quyền hạn."],
            ["Triển khai", "Xác nhận bản công khai khớp với commit dự kiến và chạy trên thiết bị di động."],
            ["Tiêu đề và mô tả meta", "Kiểm tra tiêu đề và mô tả của các trang công khai quan trọng."],
            ["URL chuẩn và Open Graph", "Kiểm tra URL chuẩn và bản xem trước khi chia sẻ."],
            ["robots.txt", "Kiểm tra thiết lập lập chỉ mục; tệp này không bảo vệ dữ liệu riêng tư."],
            ["sitemap.xml", "Đưa các trang công khai quan trọng vào sơ đồ trang web."],
            ["Cấu trúc H1/H2", "Kiểm tra phân cấp tiêu đề và một H1 chính trên mỗi trang."],
            ["Khả năng tiếp cận trên thiết bị di động", "Kiểm tra thao tác chạm, độ tương phản, nhãn và tiêu điểm."],
            ["Hiệu năng", "Kiểm tra kích thước hình ảnh và mã lệnh, thời gian tải và tốc độ phản hồi."],
            ["Liên kết hỏng", "Kiểm tra các liên kết nội bộ và bên ngoài thiết yếu."],
            ["Dữ liệu có cấu trúc", "Chỉ dùng Schema.org khi mang lại giá trị thiết thực."],
            ["Google Search Console", "Xác minh quyền sở hữu và việc lập chỉ mục theo cách thủ công khi cần."],
            ["Bằng chứng bàn giao", "Ghi lại commit, URL, ảnh chụp màn hình hoặc kết quả kiểm thử."],
        ],
        "zh-Hans": [
            ["构建与测试", "运行项目，测试关键功能并记录已知故障。"],
            ["安全", "检查是否泄露机密，并审查导入、依赖项和权限。"],
            ["部署", "确认公开版本与预期提交一致，并可在移动设备上使用。"],
            ["标题和元描述", "检查重要公开页面的标题和描述。"],
            ["规范网址与 Open Graph", "检查规范网址及分享预览。"],
            ["robots.txt", "检查索引设置是否符合预期；此文件不保护私密数据。"],
            ["sitemap.xml", "将重要的公开页面纳入网站地图。"],
            ["H1/H2 结构", "检查标题层级，并确保每个页面有一个主要的 H1 标题。"],
            ["移动无障碍", "检查触控导航、对比度、标签和焦点。"],
            ["性能", "检查图片和脚本大小、加载时间及响应速度。"],
            ["失效链接", "检查关键的站内和站外链接。"],
            ["结构化数据", "仅在确有价值时使用 Schema.org。"],
            ["Google Search Console", "需要时手动验证所有权和索引状态。"],
            ["交付凭证", "记录提交、网址、屏幕截图或测试结果。"],
        ],
    ]
}
