import Foundation

/// Sign-in and email-verification copy that complements NativeCommerceCopy.
/// Every supported shell language is complete.
enum NativeAuthCopy {
    enum Key: Int, CaseIterable {
        case createSpaceTitle, welcomeBackTitle, createSpaceSubtitle, welcomeBackSubtitle
        case otherSignInOptions, welcomeVekaidTitle, showPassword, hidePassword
        case accountTypeLabel, verifyTitle, linkNotOpeningTitle, linkNotOpeningBody
        case verificationLinkLabel, verifyInAppAction, linkNotConfirmed
    }

    static let locales = NativeShellLocale.supported

    static func text(_ key: Key, _ locale: String) -> String {
        let table = rows[locale] ?? rows["en"]!
        return table[key.rawValue]
    }

    static func hasCompleteCopy(_ locale: String) -> Bool {
        guard let table = rows[locale], table.count == Key.allCases.count else { return false }
        return table.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static let rows: [String: [String]] = [
        "fr": [
            "Crée ton espace.", "Heureux de te retrouver.",
            "Commence avec ton adresse e-mail. Tu vérifieras ton adresse à l’étape suivante.",
            "Retrouve tes projets, tes apprentissages et ta veille dans ton espace personnel.",
            "Autres options de connexion", "Bienvenue dans VEKAID.", "Afficher le mot de passe", "Masquer le mot de passe",
            "Type de compte", "Vérifie ton adresse", "Le lien ne s’ouvre pas ?",
            "Vérifie aussi les indésirables. Copie le lien du dernier e-mail VEKAID et colle-le ici, sans le partager.",
            "Lien de vérification", "Vérifier dans VEKAID",
            "Vérification non confirmée. Demande un nouveau lien et réessaie."
        ],
        "en": [
            "Create your space.", "Welcome back.",
            "Start with your email address. You’ll verify it in the next step.",
            "Return to your projects, learning and news in your personal space.",
            "Other sign-in options", "Welcome to VEKAID.", "Show password", "Hide password",
            "Account type", "Verify your address", "Link not opening?",
            "Check spam too. Copy the link from the latest VEKAID email and paste it here. Do not share it.",
            "Verification link", "Verify in VEKAID",
            "Verification not confirmed. Request a new link and try again."
        ],
        "ar": [
            "أنشئ مساحتك.", "مرحبًا بعودتك.",
            "ابدأ بعنوان بريدك الإلكتروني. ستتحقق منه في الخطوة التالية.",
            "عُد إلى مشاريعك وتعلّمك وأخبارك في مساحتك الشخصية.",
            "خيارات تسجيل دخول أخرى", "مرحبًا بك في VEKAID.", "إظهار كلمة المرور", "إخفاء كلمة المرور",
            "نوع الحساب", "تحقّق من عنوانك", "ألا يُفتح الرابط؟",
            "تحقّق أيضًا من مجلد الرسائل غير المرغوب فيها. انسخ الرابط من آخر بريد VEKAID والصقه هنا، دون مشاركته.",
            "رابط التحقق", "التحقق داخل VEKAID",
            "لم يتم تأكيد التحقق. اطلب رابطًا جديدًا وحاول مرة أخرى."
        ],
        "de": [
            "Erstelle deinen Bereich.", "Willkommen zurück.",
            "Beginne mit deiner E-Mail-Adresse. Du bestätigst sie im nächsten Schritt.",
            "Finde deine Projekte, dein Lernen und deine Nachrichten in deinem persönlichen Bereich wieder.",
            "Weitere Anmeldeoptionen", "Willkommen bei VEKAID.", "Passwort anzeigen", "Passwort ausblenden",
            "Kontotyp", "Bestätige deine Adresse", "Link lässt sich nicht öffnen?",
            "Prüfe auch den Spam-Ordner. Kopiere den Link aus der letzten VEKAID-E-Mail und füge ihn hier ein. Teile ihn nicht.",
            "Bestätigungslink", "In VEKAID bestätigen",
            "Bestätigung nicht abgeschlossen. Fordere einen neuen Link an und versuche es erneut."
        ],
        "es": [
            "Crea tu espacio.", "Nos alegra verte de nuevo.",
            "Empieza con tu dirección de correo. La verificarás en el siguiente paso.",
            "Recupera tus proyectos, aprendizajes y actualidad en tu espacio personal.",
            "Otras opciones de inicio de sesión", "Te damos la bienvenida a VEKAID.", "Mostrar contraseña", "Ocultar contraseña",
            "Tipo de cuenta", "Verifica tu dirección", "¿No se abre el enlace?",
            "Revisa también el correo no deseado. Copia el enlace del último correo de VEKAID y pégalo aquí; no lo compartas.",
            "Enlace de verificación", "Verificar en VEKAID",
            "No se confirmó la verificación. Pide un enlace nuevo e inténtalo de nuevo."
        ],
        "hi": [
            "अपना स्पेस बनाएँ।", "फिर से स्वागत है।",
            "अपने ईमेल पते से शुरू करें। अगले चरण में आप उसे सत्यापित करेंगे।",
            "अपने व्यक्तिगत स्पेस में अपने प्रोजेक्ट, सीख और समाचार फिर से पाएँ।",
            "साइन-इन के अन्य विकल्प", "VEKAID में आपका स्वागत है।", "पासवर्ड दिखाएँ", "पासवर्ड छिपाएँ",
            "खाते का प्रकार", "अपना पता सत्यापित करें", "लिंक नहीं खुल रहा?",
            "स्पैम भी जाँचें। नवीनतम VEKAID ईमेल से लिंक कॉपी करें और यहाँ चिपकाएँ, उसे किसी के साथ साझा न करें।",
            "सत्यापन लिंक", "VEKAID में सत्यापित करें",
            "सत्यापन की पुष्टि नहीं हुई। नया लिंक माँगें और फिर से कोशिश करें।"
        ],
        "id": [
            "Buat ruang Anda.", "Senang melihat Anda kembali.",
            "Mulai dengan alamat email Anda. Anda akan memverifikasinya di langkah berikutnya.",
            "Temukan kembali proyek, pembelajaran, dan berita Anda di ruang pribadi.",
            "Opsi masuk lainnya", "Selamat datang di VEKAID.", "Tampilkan kata sandi", "Sembunyikan kata sandi",
            "Jenis akun", "Verifikasi alamat Anda", "Tautan tidak terbuka?",
            "Periksa juga folder spam. Salin tautan dari email VEKAID terbaru dan tempel di sini. Jangan bagikan.",
            "Tautan verifikasi", "Verifikasi di VEKAID",
            "Verifikasi belum dikonfirmasi. Minta tautan baru dan coba lagi."
        ],
        "it": [
            "Crea il tuo spazio.", "Bentornato.",
            "Inizia con il tuo indirizzo email. Lo verificherai nel passaggio successivo.",
            "Ritrova progetti, apprendimento e notizie nel tuo spazio personale.",
            "Altre opzioni di accesso", "Benvenuto in VEKAID.", "Mostra password", "Nascondi password",
            "Tipo di account", "Verifica il tuo indirizzo", "Il link non si apre?",
            "Controlla anche lo spam. Copia il link dall’ultima email VEKAID e incollalo qui, senza condividerlo.",
            "Link di verifica", "Verifica in VEKAID",
            "Verifica non confermata. Richiedi un nuovo link e riprova."
        ],
        "ja": [
            "スペースを作成しましょう。", "おかえりなさい。",
            "メールアドレスから始めます。次の手順で確認します。",
            "プロジェクト、学習、ニュースを個人スペースで確認できます。",
            "その他のサインイン方法", "VEKAID へようこそ。", "パスワードを表示", "パスワードを非表示",
            "アカウントの種類", "メールアドレスを確認", "リンクが開きませんか？",
            "迷惑メールも確認してください。最新の VEKAID メールからリンクをコピーしてここに貼り付けてください。共有しないでください。",
            "確認リンク", "VEKAID で確認",
            "確認が完了しませんでした。新しいリンクを申請して再試行してください。"
        ],
        "ko": [
            "공간을 만들어 보세요.", "다시 만나 반갑습니다.",
            "이메일 주소로 시작하세요. 다음 단계에서 인증합니다.",
            "프로젝트, 학습, 뉴스를 개인 공간에서 다시 확인하세요.",
            "다른 로그인 옵션", "VEKAID에 오신 것을 환영합니다.", "비밀번호 표시", "비밀번호 숨기기",
            "계정 유형", "이메일 주소 인증", "링크가 열리지 않나요?",
            "스팸함도 확인하세요. 최신 VEKAID 이메일의 링크를 복사해 여기에 붙여 넣고 다른 사람과 공유하지 마세요.",
            "인증 링크", "VEKAID에서 인증",
            "인증이 확인되지 않았습니다. 새 링크를 요청한 뒤 다시 시도하세요."
        ],
        "nl": [
            "Maak je ruimte aan.", "Welkom terug.",
            "Begin met je e-mailadres. Je bevestigt het in de volgende stap.",
            "Vind je projecten, leerstof en nieuws terug in je persoonlijke ruimte.",
            "Andere aanmeldopties", "Welkom bij VEKAID.", "Wachtwoord tonen", "Wachtwoord verbergen",
            "Accounttype", "Bevestig je adres", "Link opent niet?",
            "Controleer ook je spammap. Kopieer de link uit de nieuwste VEKAID-e-mail en plak hem hier. Deel hem niet.",
            "Bevestigingslink", "Bevestigen in VEKAID",
            "Bevestiging niet voltooid. Vraag een nieuwe link aan en probeer het opnieuw."
        ],
        "pt": [
            "Crie seu espaço.", "Que bom ver você de novo.",
            "Comece com seu endereço de e-mail. Você o verificará na próxima etapa.",
            "Reencontre seus projetos, aprendizados e notícias no seu espaço pessoal.",
            "Outras opções de acesso", "Boas-vindas ao VEKAID.", "Mostrar senha", "Ocultar senha",
            "Tipo de conta", "Verifique seu endereço", "O link não abre?",
            "Verifique também o spam. Copie o link do e-mail mais recente do VEKAID e cole aqui. Não o compartilhe.",
            "Link de verificação", "Verificar no VEKAID",
            "Verificação não confirmada. Solicite um novo link e tente novamente."
        ],
        "ru": [
            "Создайте своё пространство.", "С возвращением.",
            "Начните с адреса электронной почты. Вы подтвердите его на следующем шаге.",
            "Проекты, обучение и новости снова доступны в вашем личном пространстве.",
            "Другие способы входа", "Добро пожаловать в VEKAID.", "Показать пароль", "Скрыть пароль",
            "Тип аккаунта", "Подтвердите адрес", "Ссылка не открывается?",
            "Проверьте также папку со спамом. Скопируйте ссылку из последнего письма VEKAID и вставьте её сюда. Не передавайте её другим.",
            "Ссылка для подтверждения", "Подтвердить в VEKAID",
            "Подтверждение не завершено. Запросите новую ссылку и повторите попытку."
        ],
        "tr": [
            "Alanını oluştur.", "Tekrar hoş geldin.",
            "E-posta adresinle başla. Sonraki adımda adresini doğrulayacaksın.",
            "Projelerini, öğrendiklerini ve haberlerini kişisel alanında yeniden bul.",
            "Diğer giriş seçenekleri", "VEKAID’e hoş geldin.", "Şifreyi göster", "Şifreyi gizle",
            "Hesap türü", "Adresini doğrula", "Bağlantı açılmıyor mu?",
            "Gereksiz posta klasörünü de kontrol et. En son VEKAID e-postasındaki bağlantıyı kopyalayıp buraya yapıştır; kimseyle paylaşma.",
            "Doğrulama bağlantısı", "VEKAID’de doğrula",
            "Doğrulama onaylanmadı. Yeni bir bağlantı isteyip tekrar dene."
        ],
        "vi": [
            "Tạo không gian của bạn.", "Chào mừng bạn trở lại.",
            "Bắt đầu với địa chỉ email. Bạn sẽ xác minh địa chỉ ở bước tiếp theo.",
            "Tìm lại dự án, việc học và tin tức trong không gian cá nhân của bạn.",
            "Các tùy chọn đăng nhập khác", "Chào mừng đến với VEKAID.", "Hiện mật khẩu", "Ẩn mật khẩu",
            "Loại tài khoản", "Xác minh địa chỉ của bạn", "Liên kết không mở?",
            "Hãy kiểm tra cả thư rác. Sao chép liên kết từ email VEKAID mới nhất và dán vào đây. Không chia sẻ liên kết.",
            "Liên kết xác minh", "Xác minh trong VEKAID",
            "Chưa xác nhận xác minh. Hãy yêu cầu liên kết mới và thử lại."
        ],
        "zh-Hans": [
            "创建你的空间。", "欢迎回来。",
            "从邮箱地址开始。下一步将验证该地址。",
            "在个人空间中找回你的项目、学习进度和资讯。",
            "其他登录方式", "欢迎使用 VEKAID。", "显示密码", "隐藏密码",
            "账户类型", "验证你的邮箱地址", "链接打不开？",
            "也请检查垃圾邮件。复制最新 VEKAID 邮件中的链接并粘贴到这里，不要分享给他人。",
            "验证链接", "在 VEKAID 中验证",
            "验证未确认。请重新发送链接后再试。"
        ]
    ]
}
