import Foundation

/// Copy for the seven optional personal-setup questions, the local identity header
/// and the local photo picker. Every supported shell language is complete.
enum NativePersonalSetupCopy {
    enum Key: Int, CaseIterable {
        case roleTitle, roleBody, levelTitle, levelBody, goalTitle, goalBody
        case interestTitle, interestBody, paceTitle, paceBody, nameTitle, nameBody
        case photoTitle, photoBody
        case levelNew, levelSome, levelExperienced
        case goalLearn, goalJob, goalBuild, goalWatch
        case interestSecurity, interestAI, interestDev, interestSystems
        case interestCloud, interestData, interestMobile, interestAll
        case minutes, optionalNote, continueAction, openSpaceAction, aliasPlaceholder
        case hello, yourSpace, choosePhoto, photoFailed, removePhoto, photoLocal
    }

    static let locales = NativeShellLocale.supported

    static func text(_ key: Key, _ locale: String) -> String {
        row(locale)[key.rawValue]
    }

    static func minutes(_ count: Int, _ locale: String) -> String {
        text(.minutes, locale).replacingOccurrences(of: "{n}", with: String(count))
    }

    static func greeting(_ name: String, _ locale: String) -> String {
        text(.hello, locale).replacingOccurrences(of: "{name}", with: name)
    }

    static func hasCompleteCopy(_ locale: String) -> Bool {
        guard let values = rows[locale], values.count == Key.allCases.count else { return false }
        return values.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static func row(_ locale: String) -> [String] {
        rows[locale] ?? rows["en"]!
    }

    // Titles, explanations, levels (3), goals (4), interests (8), then utility labels.
    private static let rows: [String: [String]] = [
        "fr": [
            "Quel est ton profil ?", "Les outils et contenus de ton espace s’adaptent à ton métier.",
            "Où en es-tu ?", "On ajuste le volume de la première révision à ton niveau.",
            "Quel est ton objectif ?", "Ton accueil mettra en avant ce qui te rapproche de ton objectif.",
            "Qu’est-ce qui t’intéresse ?", "Tes recommandations et ta veille donnent la priorité à ce sujet.",
            "À ton rythme", "Choisis un objectif de temps réaliste. Tu pourras le modifier.",
            "Comment t’appeler ?", "Un prénom ou un pseudo suffit. Tu peux aussi ne rien indiquer.",
            "Ton espace, ton image", "Personnalise ton profil avec une photo ou garde ton avatar par défaut.",
            "Je découvre", "J’ai des bases", "Je pratique déjà",
            "Apprendre", "Trouver un emploi", "Construire des projets", "Rester à jour",
            "Cybersécurité", "IA", "Développement", "Systèmes & réseaux",
            "Cloud & DevOps", "Données & recherche", "Mobile & logiciels", "Toute la tech",
            "{n} min", "Facultatif · Modifiable dans ton profil", "Continuer", "Ouvrir mon espace",
            "Ton prénom ou pseudo", "Bonjour, {name}", "Ton espace",
            "Choisir une photo", "Impossible de lire cette photo.", "Retirer la photo",
            "Photo conservée sur cet appareil."
        ],
        "en": [
            "What describes you?", "Your workspace and content adapt to your profession.",
            "Where are you starting?", "We adjust the size of the first review to your experience.",
            "What is your goal?", "Your home prioritizes what helps you reach your goal.",
            "What interests you?", "Your recommendations and briefing prioritize this topic.",
            "At your own pace", "Choose a realistic time goal. You can change it later.",
            "What should we call you?", "A first name or nickname is enough. You can also leave it blank.",
            "Your space, your photo", "Make your profile yours with a photo or keep the default avatar.",
            "New to it", "Some experience", "Experienced",
            "Learn", "Find a job", "Build projects", "Stay informed",
            "Cybersecurity", "AI", "Development", "Systems & networks",
            "Cloud & DevOps", "Data & research", "Mobile & software", "All tech",
            "{n} min", "Optional · Editable in Profile", "Continue", "Open my space",
            "Your name or nickname", "Hello, {name}", "Your space",
            "Choose a photo", "Unable to read this photo.", "Remove photo",
            "Photo stays on this device."
        ],
        "ar": [
            "ما الذي يصفك؟", "تتكيّف أدوات مساحتك ومحتواها مع مهنتك.",
            "من أين تبدأ؟", "نضبط حجم أول مراجعة حسب خبرتك.",
            "ما هدفك؟", "تعرض صفحتك الرئيسية أولًا ما يساعدك على تحقيق هدفك.",
            "بماذا تهتم؟", "تعطي توصياتك وموجزك الأولوية لهذا الموضوع.",
            "بالوتيرة التي تناسبك", "اختر هدفًا زمنيًا واقعيًا. يمكنك تغييره لاحقًا.",
            "بماذا نناديك؟", "يكفي الاسم الأول أو لقب. يمكنك أيضًا تركه فارغًا.",
            "مساحتك وصورتك", "خصّص ملفك بصورة أو أبقِ الصورة الرمزية الافتراضية.",
            "أبدأ من الصفر", "لديّ أساسيات", "أمارس بالفعل",
            "التعلّم", "العثور على عمل", "بناء المشاريع", "البقاء على اطّلاع",
            "الأمن السيبراني", "الذكاء الاصطناعي", "التطوير", "الأنظمة والشبكات",
            "السحابة وDevOps", "البيانات والبحث", "الهاتف المحمول والبرمجيات", "كل التقنيات",
            "{n} دقيقة", "اختياري · قابل للتعديل في الملف الشخصي", "متابعة", "فتح مساحتي",
            "اسمك الأول أو لقبك", "مرحبًا، {name}", "مساحتك",
            "اختيار صورة", "تعذّرت قراءة هذه الصورة.", "إزالة الصورة",
            "تبقى الصورة على هذا الجهاز."
        ],
        "de": [
            "Was beschreibt dich?", "Die Werkzeuge und Inhalte deines Bereichs passen sich deinem Beruf an.",
            "Wo stehst du gerade?", "Wir passen den Umfang der ersten Wiederholung an deine Erfahrung an.",
            "Was ist dein Ziel?", "Deine Startseite stellt hervor, was dich deinem Ziel näher bringt.",
            "Wofür interessierst du dich?", "Deine Empfehlungen und dein Briefing priorisieren dieses Thema.",
            "In deinem Tempo", "Wähle ein realistisches Zeitziel. Du kannst es später ändern.",
            "Wie sollen wir dich nennen?", "Ein Vorname oder Spitzname reicht. Du kannst das Feld auch leer lassen.",
            "Dein Bereich, dein Bild", "Personalisiere dein Profil mit einem Foto oder behalte den Standard-Avatar.",
            "Ich fange an", "Ich habe Grundlagen", "Ich praktiziere schon",
            "Lernen", "Einen Job finden", "Projekte aufbauen", "Auf dem Laufenden bleiben",
            "Cybersicherheit", "KI", "Entwicklung", "Systeme & Netzwerke",
            "Cloud & DevOps", "Daten & Forschung", "Mobile & Software", "Alle Tech-Themen",
            "{n} Min.", "Freiwillig · Im Profil änderbar", "Weiter", "Meinen Bereich öffnen",
            "Dein Vorname oder Spitzname", "Hallo, {name}", "Dein Bereich",
            "Foto auswählen", "Dieses Foto konnte nicht gelesen werden.", "Foto entfernen",
            "Das Foto bleibt auf diesem Gerät."
        ],
        "es": [
            "¿Qué te describe?", "Las herramientas y contenidos de tu espacio se adaptan a tu profesión.",
            "¿Dónde empiezas?", "Ajustamos el volumen del primer repaso a tu experiencia.",
            "¿Cuál es tu objetivo?", "Tu inicio destaca lo que te acerca a tu objetivo.",
            "¿Qué te interesa?", "Tus recomendaciones y tu boletín dan prioridad a este tema.",
            "A tu ritmo", "Elige un objetivo de tiempo realista. Podrás cambiarlo.",
            "¿Cómo te llamamos?", "Basta un nombre o apodo. También puedes dejarlo en blanco.",
            "Tu espacio, tu imagen", "Personaliza tu perfil con una foto o conserva el avatar predeterminado.",
            "Estoy empezando", "Tengo bases", "Ya practico",
            "Aprender", "Encontrar empleo", "Crear proyectos", "Mantenerme al día",
            "Ciberseguridad", "IA", "Desarrollo", "Sistemas y redes",
            "Cloud y DevOps", "Datos e investigación", "Móvil y software", "Toda la tecnología",
            "{n} min", "Opcional · Editable en tu perfil", "Continuar", "Abrir mi espacio",
            "Tu nombre o apodo", "Hola, {name}", "Tu espacio",
            "Elegir una foto", "No se puede leer esta foto.", "Quitar foto",
            "La foto se queda en este dispositivo."
        ],
        "hi": [
            "आपको क्या बेहतर बताता है?", "आपके स्पेस के टूल और सामग्री आपके पेशे के अनुसार ढलते हैं।",
            "आप कहाँ से शुरू कर रहे हैं?", "हम आपके अनुभव के अनुसार पहले रिवीज़न का आकार तय करते हैं।",
            "आपका लक्ष्य क्या है?", "आपका होम उसी को आगे रखता है जो आपको लक्ष्य के करीब ले जाए।",
            "आपकी रुचि किसमें है?", "आपकी सिफ़ारिशें और ब्रीफ़िंग इस विषय को प्राथमिकता देती हैं।",
            "अपनी गति से", "वास्तविक समय लक्ष्य चुनें। आप उसे बाद में बदल सकते हैं।",
            "हम आपको किस नाम से बुलाएँ?", "पहला नाम या उपनाम काफ़ी है। आप इसे खाली भी छोड़ सकते हैं।",
            "आपका स्पेस, आपकी तस्वीर", "तस्वीर से अपनी प्रोफ़ाइल निजी बनाएँ या डिफ़ॉल्ट अवतार रखें।",
            "मैं नया हूँ", "मुझे बुनियादी बातें आती हैं", "मैं अभ्यास करता हूँ",
            "सीखना", "नौकरी खोजना", "प्रोजेक्ट बनाना", "अपडेट रहना",
            "साइबर सुरक्षा", "एआई", "डेवलपमेंट", "सिस्टम और नेटवर्क",
            "क्लाउड और DevOps", "डेटा और शोध", "मोबाइल और सॉफ़्टवेयर", "सभी टेक",
            "{n} मिनट", "वैकल्पिक · प्रोफ़ाइल में बदलें", "जारी रखें", "मेरा स्पेस खोलें",
            "आपका नाम या उपनाम", "नमस्ते, {name}", "आपका स्पेस",
            "फ़ोटो चुनें", "यह फ़ोटो पढ़ी नहीं जा सकी।", "फ़ोटो हटाएँ",
            "फ़ोटो इसी डिवाइस पर रहती है।"
        ],
        "id": [
            "Apa yang menggambarkan Anda?", "Alat dan konten ruang Anda menyesuaikan profesi Anda.",
            "Dari mana Anda memulai?", "Kami menyesuaikan jumlah ulasan pertama dengan pengalaman Anda.",
            "Apa tujuan Anda?", "Beranda Anda mengutamakan hal yang mendekatkan Anda ke tujuan.",
            "Apa yang menarik bagi Anda?", "Rekomendasi dan buletin Anda memprioritaskan topik ini.",
            "Sesuai ritme Anda", "Pilih target waktu yang realistis. Anda dapat mengubahnya nanti.",
            "Mau dipanggil apa?", "Nama depan atau nama panggilan sudah cukup. Anda juga bisa mengosongkannya.",
            "Ruang Anda, foto Anda", "Personalisasikan profil dengan foto atau pertahankan avatar bawaan.",
            "Saya pemula", "Saya punya dasar", "Saya sudah berlatih",
            "Belajar", "Mencari kerja", "Membangun proyek", "Tetap terkini",
            "Keamanan siber", "AI", "Pengembangan", "Sistem & jaringan",
            "Cloud & DevOps", "Data & riset", "Seluler & perangkat lunak", "Semua teknologi",
            "{n} mnt", "Opsional · Dapat diubah di Profil", "Lanjutkan", "Buka ruang saya",
            "Nama atau nama panggilan Anda", "Halo, {name}", "Ruang Anda",
            "Pilih foto", "Foto ini tidak dapat dibaca.", "Hapus foto",
            "Foto tetap di perangkat ini."
        ],
        "it": [
            "Cosa ti descrive?", "Gli strumenti e i contenuti del tuo spazio si adattano alla tua professione.",
            "Da dove parti?", "Adattiamo la quantità del primo ripasso alla tua esperienza.",
            "Qual è il tuo obiettivo?", "La tua home mette in risalto ciò che ti avvicina all’obiettivo.",
            "Cosa ti interessa?", "I tuoi consigli e il tuo briefing danno priorità a questo tema.",
            "Al tuo ritmo", "Scegli un obiettivo di tempo realistico. Potrai cambiarlo.",
            "Come vuoi essere chiamato?", "Basta un nome o un soprannome. Puoi anche lasciare vuoto.",
            "Il tuo spazio, la tua immagine", "Personalizza il profilo con una foto o mantieni l’avatar predefinito.",
            "Sto iniziando", "Ho le basi", "Pratico già",
            "Imparare", "Trovare lavoro", "Costruire progetti", "Restare aggiornato",
            "Cybersicurezza", "IA", "Sviluppo", "Sistemi e reti",
            "Cloud e DevOps", "Dati e ricerca", "Mobile e software", "Tutta la tecnologia",
            "{n} min", "Facoltativo · Modificabile nel profilo", "Continua", "Apri il mio spazio",
            "Il tuo nome o soprannome", "Ciao, {name}", "Il tuo spazio",
            "Scegli una foto", "Impossibile leggere questa foto.", "Rimuovi foto",
            "La foto resta su questo dispositivo."
        ],
        "ja": [
            "あなたに近いのは？", "あなたのスペースのツールと内容が職業に合わせて調整されます。",
            "どこから始めますか？", "経験に合わせて最初の復習の量を調整します。",
            "目標は何ですか？", "ホームでは、目標に近づく内容が優先されます。",
            "興味があるのは？", "おすすめとブリーフィングでこのトピックを優先します。",
            "自分のペースで", "無理のない時間目標を選んでください。後から変更できます。",
            "何と呼べばよいですか？", "名前やニックネームだけで十分です。空欄のままにもできます。",
            "あなたのスペース、あなたの写真", "写真でプロフィールを自分らしくするか、既定のアバターを使えます。",
            "初心者です", "基本は知っています", "すでに実践しています",
            "学ぶ", "仕事を見つける", "プロジェクトを作る", "最新情報を追う",
            "サイバーセキュリティ", "AI", "開発", "システムとネットワーク",
            "クラウドと DevOps", "データと研究", "モバイルとソフトウェア", "すべてのテクノロジー",
            "{n} 分", "任意 · プロフィールで変更可能", "続ける", "マイスペースを開く",
            "名前またはニックネーム", "こんにちは、{name}", "あなたのスペース",
            "写真を選ぶ", "この写真を読み込めません。", "写真を削除",
            "写真はこのデバイスにのみ保存されます。"
        ],
        "ko": [
            "어떤 프로필이 가장 가깝나요?", "공간의 도구와 콘텐츠가 직업에 맞게 조정됩니다.",
            "어디서 시작하시나요?", "경험에 맞춰 첫 복습 분량을 조정합니다.",
            "목표는 무엇인가요?", "홈에서 목표에 가까워지는 내용을 우선 보여 줍니다.",
            "어떤 주제에 관심이 있나요?", "추천과 브리핑에서 이 주제를 우선합니다.",
            "나만의 속도로", "현실적인 시간 목표를 선택하세요. 나중에 바꿀 수 있습니다.",
            "어떻게 불러 드릴까요?", "이름이나 별명이면 충분합니다. 비워 둘 수도 있습니다.",
            "나의 공간, 나의 사진", "사진으로 프로필을 꾸미거나 기본 아바타를 유지하세요.",
            "입문자입니다", "기본기는 있습니다", "이미 실천하고 있습니다",
            "배우기", "일자리 찾기", "프로젝트 만들기", "최신 정보 따라가기",
            "사이버 보안", "AI", "개발", "시스템 및 네트워크",
            "클라우드 및 DevOps", "데이터 및 연구", "모바일 및 소프트웨어", "모든 기술",
            "{n}분", "선택 사항 · 프로필에서 변경 가능", "계속", "내 공간 열기",
            "이름 또는 별명", "안녕하세요, {name}님", "내 공간",
            "사진 선택", "이 사진을 읽을 수 없습니다.", "사진 제거",
            "사진은 이 기기에만 보관됩니다."
        ],
        "nl": [
            "Wat past bij jou?", "De tools en inhoud van je ruimte passen zich aan je beroep aan.",
            "Waar begin je?", "We stemmen de omvang van de eerste herhaling af op je ervaring.",
            "Wat is je doel?", "Je startpagina benadrukt wat je dichter bij je doel brengt.",
            "Wat interesseert je?", "Je aanbevelingen en briefing geven dit onderwerp voorrang.",
            "In je eigen tempo", "Kies een realistisch tijdsdoel. Je kunt het later wijzigen.",
            "Hoe mogen we je noemen?", "Een voornaam of bijnaam is genoeg. Je kunt het ook leeg laten.",
            "Jouw ruimte, jouw foto", "Maak je profiel persoonlijk met een foto of behoud de standaardavatar.",
            "Ik begin net", "Ik ken de basis", "Ik oefen al",
            "Leren", "Werk vinden", "Projecten bouwen", "Bijblijven",
            "Cybersecurity", "AI", "Ontwikkeling", "Systemen & netwerken",
            "Cloud & DevOps", "Data & onderzoek", "Mobiel & software", "Alle technologie",
            "{n} min", "Optioneel · Aanpasbaar in Profiel", "Doorgaan", "Mijn ruimte openen",
            "Je naam of bijnaam", "Hallo, {name}", "Jouw ruimte",
            "Foto kiezen", "Deze foto kan niet worden gelezen.", "Foto verwijderen",
            "De foto blijft op dit apparaat."
        ],
        "pt": [
            "O que descreve você?", "As ferramentas e o conteúdo do seu espaço se adaptam à sua profissão.",
            "Onde você está começando?", "Ajustamos o volume da primeira revisão à sua experiência.",
            "Qual é o seu objetivo?", "Sua página inicial destaca o que aproxima você do objetivo.",
            "Do que você gosta?", "Suas recomendações e seu boletim priorizam este tema.",
            "No seu ritmo", "Escolha uma meta de tempo realista. Você poderá alterá-la.",
            "Como devemos chamar você?", "Um nome ou apelido basta. Você também pode deixar em branco.",
            "Seu espaço, sua foto", "Personalize seu perfil com uma foto ou mantenha o avatar padrão.",
            "Estou começando", "Tenho noções básicas", "Já pratico",
            "Aprender", "Encontrar emprego", "Construir projetos", "Me manter atualizado",
            "Cibersegurança", "IA", "Desenvolvimento", "Sistemas e redes",
            "Cloud e DevOps", "Dados e pesquisa", "Celular e software", "Toda a tecnologia",
            "{n} min", "Opcional · Editável no perfil", "Continuar", "Abrir meu espaço",
            "Seu nome ou apelido", "Olá, {name}", "Seu espaço",
            "Escolher uma foto", "Não foi possível ler esta foto.", "Remover foto",
            "A foto permanece neste dispositivo."
        ],
        "ru": [
            "Что вам ближе?", "Инструменты и материалы вашего пространства подстраиваются под вашу профессию.",
            "С чего вы начинаете?", "Объём первого повторения зависит от вашего опыта.",
            "Какая у вас цель?", "На главной первыми показываются материалы, ведущие к цели.",
            "Что вам интересно?", "Рекомендации и сводка отдают приоритет этой теме.",
            "В удобном темпе", "Выберите реалистичную цель по времени. Её можно изменить позже.",
            "Как к вам обращаться?", "Достаточно имени или псевдонима. Можно оставить поле пустым.",
            "Ваше пространство, ваше фото", "Добавьте фото в профиль или оставьте стандартный аватар.",
            "Я только начинаю", "У меня есть основы", "Я уже практикуюсь",
            "Учиться", "Найти работу", "Создавать проекты", "Быть в курсе",
            "Кибербезопасность", "ИИ", "Разработка", "Системы и сети",
            "Облака и DevOps", "Данные и исследования", "Мобильные технологии и ПО", "Вся технологическая сфера",
            "{n} мин", "Необязательно · Можно изменить в профиле", "Продолжить", "Открыть моё пространство",
            "Имя или псевдоним", "Здравствуйте, {name}", "Ваше пространство",
            "Выбрать фото", "Не удалось прочитать это фото.", "Удалить фото",
            "Фото хранится только на этом устройстве."
        ],
        "tr": [
            "Seni en iyi ne anlatır?", "Alanındaki araçlar ve içerikler mesleğine uyum sağlar.",
            "Nereden başlıyorsun?", "İlk tekrarın kapsamını deneyimine göre ayarlarız.",
            "Hedefin ne?", "Ana sayfan hedefine yaklaştıran içerikleri öne çıkarır.",
            "Neler ilgini çekiyor?", "Önerilerin ve bültenin bu konuya öncelik verir.",
            "Kendi hızında", "Gerçekçi bir süre hedefi seç. Daha sonra değiştirebilirsin.",
            "Sana nasıl seslenelim?", "Bir ad veya takma ad yeterli. Boş da bırakabilirsin.",
            "Senin alanın, senin fotoğrafın", "Profilini bir fotoğrafla kişiselleştir veya varsayılan avatarı koru.",
            "Yeni başlıyorum", "Temellerim var", "Zaten pratik yapıyorum",
            "Öğrenmek", "İş bulmak", "Projeler geliştirmek", "Güncel kalmak",
            "Siber güvenlik", "Yapay zekâ", "Geliştirme", "Sistemler ve ağlar",
            "Bulut ve DevOps", "Veri ve araştırma", "Mobil ve yazılım", "Tüm teknolojiler",
            "{n} dk", "İsteğe bağlı · Profilde düzenlenebilir", "Devam et", "Alanımı aç",
            "Adın veya takma adın", "Merhaba, {name}", "Senin alanın",
            "Fotoğraf seç", "Bu fotoğraf okunamadı.", "Fotoğrafı kaldır",
            "Fotoğraf bu cihazda kalır."
        ],
        "vi": [
            "Điều gì mô tả bạn?", "Công cụ và nội dung trong không gian của bạn thích ứng với nghề nghiệp.",
            "Bạn bắt đầu từ đâu?", "Chúng tôi điều chỉnh lượng ôn tập đầu tiên theo kinh nghiệm của bạn.",
            "Mục tiêu của bạn là gì?", "Trang chủ ưu tiên nội dung đưa bạn đến gần mục tiêu hơn.",
            "Bạn quan tâm điều gì?", "Đề xuất và bản tin của bạn ưu tiên chủ đề này.",
            "Theo nhịp của bạn", "Chọn mục tiêu thời gian thực tế. Bạn có thể đổi sau.",
            "Chúng tôi nên gọi bạn là gì?", "Tên hoặc biệt danh là đủ. Bạn cũng có thể để trống.",
            "Không gian của bạn, ảnh của bạn", "Cá nhân hóa hồ sơ bằng ảnh hoặc giữ ảnh đại diện mặc định.",
            "Tôi mới bắt đầu", "Tôi có kiến thức cơ bản", "Tôi đã thực hành",
            "Học tập", "Tìm việc làm", "Xây dựng dự án", "Cập nhật kiến thức",
            "An ninh mạng", "AI", "Phát triển", "Hệ thống và mạng",
            "Đám mây và DevOps", "Dữ liệu và nghiên cứu", "Di động và phần mềm", "Mọi công nghệ",
            "{n} phút", "Không bắt buộc · Sửa trong Hồ sơ", "Tiếp tục", "Mở không gian của tôi",
            "Tên hoặc biệt danh của bạn", "Xin chào, {name}", "Không gian của bạn",
            "Chọn ảnh", "Không thể đọc ảnh này.", "Xóa ảnh",
            "Ảnh chỉ lưu trên thiết bị này."
        ],
        "zh-Hans": [
            "哪种身份最像你？", "空间中的工具和内容会随你的职业调整。",
            "你从哪里开始？", "我们会根据你的经验调整首次复习的量。",
            "你的目标是什么？", "首页会优先展示有助于你达成目标的内容。",
            "你对什么感兴趣？", "你的推荐和简报会优先呈现这个主题。",
            "按你的节奏", "选择一个现实的时间目标。之后可以随时修改。",
            "我们该怎么称呼你？", "名字或昵称即可。也可以留空。",
            "你的空间，你的照片", "用照片个性化你的个人资料，或保留默认头像。",
            "我是新手", "我有一些基础", "我已在实际练习",
            "学习", "找工作", "做项目", "跟进资讯",
            "网络安全", "人工智能", "开发", "系统与网络",
            "云与 DevOps", "数据与研究", "移动与软件", "全部科技领域",
            "{n} 分钟", "可选 · 可在个人资料中修改", "继续", "打开我的空间",
            "你的名字或昵称", "你好，{name}", "你的空间",
            "选择照片", "无法读取这张照片。", "移除照片",
            "照片仅保存在本设备上。"
        ]
    ]
}
