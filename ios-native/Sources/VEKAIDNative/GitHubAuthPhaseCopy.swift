/// Device authorization and repository statuses are presentation only.
enum GitHubAuthPhaseCopy {
    enum Key: Int, CaseIterable {
        case verifying, cancel, challenge, authorize, verified, expiredSession, back, review
        case repositories, loadRepositories, repositoryFailure, noRepositories, loadMore, recentOnly
        case extraPermissions, invalidSession, refused, expired, protectedStorage, invalidConfiguration
        case unavailable, invalidResponse
    }

    static var supportedLocales: Set<String> { Set(labels.keys) }

    static func text(_ key: Key, _ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = labels[locale] else { return false }
        return row.count == Key.allCases.count && row.allSatisfy { !$0.isEmpty }
    }

    static func key(for error: GitHubAuthError) -> Key {
        switch error {
        case .unexpectedPermissions: return .extraPermissions
        case .unauthorized: return .invalidSession
        case .refused: return .refused
        case .expired: return .expired
        case .protectedStorage: return .protectedStorage
        case .invalidConfiguration: return .invalidConfiguration
        case .unavailable, .network: return .unavailable
        case .invalidResponse: return .invalidResponse
        }
    }

    private static let labels: [String: [String]] = [
        "fr": [
            "Vérification en cours…", "Annuler", "Sur github.com, saisis ce code. Ne le partage pas et n’utilise aucun code reçu d’un tiers.",
            "Ouvrir github.com pour autoriser", "Identité GitHub vérifiée", "La session locale a expiré.",
            "Retour", "Vérifier les autorisations dans GitHub", "Mes dépôts publics",
            "Afficher mes dépôts publics", "Impossible de lire les dépôts pour le moment.", "Aucun dépôt public détenu par ce compte.",
            "Afficher la suite", "Affichage limité aux dépôts publics récents.", "GitHub a renvoyé des permissions supplémentaires. Le jeton a été refusé.",
            "Aucune session locale valide. Tu peux te reconnecter.", "Autorisation refusée sur GitHub.", "La demande ou la session a expiré. Tu peux recommencer.",
            "Le trousseau n’a pas pu être utilisé. Aucune connexion n’est confirmée.", "Le flux appareil n’est pas disponible pour ce client GitHub.", "GitHub est indisponible pour le moment. Aucun compte n’a été vérifié.",
            "Réponse GitHub inattendue. Aucun compte n’a été vérifié."
        ],
        "en": [
            "Verifying…", "Cancel", "Enter this code on github.com. Do not share it or enter a code sent by anyone else.",
            "Open github.com to authorize", "GitHub identity verified", "The local session has expired.",
            "Back", "Review authorizations on GitHub", "My public repositories",
            "Load my public repositories", "Could not load repositories right now.", "No public repositories owned by this account.",
            "Load more", "Showing recent public repositories only.", "GitHub returned extra permissions. The credential was rejected.",
            "No valid local session. You can connect again.", "Authorization was denied on GitHub.", "The request or session has expired. You can try again.",
            "The Keychain could not be used. No connection has been confirmed.", "Device sign-in is unavailable for this GitHub client.", "GitHub is temporarily unavailable. No account has been verified.",
            "Unexpected GitHub response. No account has been verified."
        ],
        "ar": [
            "جارٍ التحقق…", "إلغاء", "أدخل هذا الرمز على github.com. لا تشاركه ولا تدخل رمزًا أرسله إليك شخص آخر.",
            "فتح github.com لمنح التفويض", "تم التحقق من هوية GitHub", "انتهت صلاحية الجلسة المحلية.",
            "رجوع", "مراجعة التفويضات على GitHub", "مستودعاتي العامة",
            "تحميل مستودعاتي العامة", "تعذّر تحميل المستودعات الآن.", "لا يملك هذا الحساب أي مستودع عام.",
            "تحميل المزيد", "تُعرض المستودعات العامة الأحدث فقط.", "أعاد GitHub صلاحيات إضافية. رُفض رمز الوصول.",
            "لا توجد جلسة محلية صالحة. يمكنك تسجيل الدخول مجددًا.", "رُفض التفويض على GitHub.", "انتهت صلاحية الطلب أو الجلسة. يمكنك المحاولة مجددًا.",
            "تعذّر استخدام سلسلة المفاتيح. لم يُؤكَّد أي اتصال.", "تسجيل الدخول باستخدام الجهاز غير متاح لعميل GitHub هذا.", "GitHub غير متاح مؤقتًا. لم يتم التحقق من أي حساب.",
            "رد غير متوقع من GitHub. لم يتم التحقق من أي حساب."
        ],
        "de": [
            "Überprüfung läuft…", "Abbrechen", "Gib diesen Code auf github.com ein. Teile ihn nicht und gib keinen Code ein, den dir jemand anderes geschickt hat.",
            "github.com zur Autorisierung öffnen", "GitHub-Identität bestätigt", "Die lokale Sitzung ist abgelaufen.",
            "Zurück", "Autorisierungen auf GitHub prüfen", "Meine öffentlichen Repositories",
            "Meine öffentlichen Repositories laden", "Repositorien konnten derzeit nicht geladen werden.", "Dieses Konto besitzt keine öffentlichen Repositories.",
            "Mehr laden", "Es werden nur neuere öffentliche Repositories angezeigt.", "GitHub hat zusätzliche Berechtigungen zurückgegeben. Das Zugriffstoken wurde abgelehnt.",
            "Keine gültige lokale Sitzung. Du kannst dich erneut anmelden.", "Die Autorisierung auf GitHub wurde verweigert.", "Die Anfrage oder Sitzung ist abgelaufen. Du kannst es erneut versuchen.",
            "Der Schlüsselbund konnte nicht verwendet werden. Keine Anmeldung wurde bestätigt.", "Die Geräteanmeldung ist für diesen GitHub-Client nicht verfügbar.", "GitHub ist vorübergehend nicht verfügbar. Kein Konto wurde verifiziert.",
            "Unerwartete Antwort von GitHub. Kein Konto wurde verifiziert."
        ],
        "es": [
            "Verificando…", "Cancelar", "Introduce este código en github.com. No lo compartas ni introduzcas códigos que te haya enviado otra persona.",
            "Abrir github.com para autorizar", "Identidad de GitHub verificada", "La sesión local ha caducado.",
            "Volver", "Revisar las autorizaciones en GitHub", "Mis repositorios públicos",
            "Cargar mis repositorios públicos", "No se pudieron cargar los repositorios en este momento.", "Esta cuenta no posee repositorios públicos.",
            "Cargar más", "Solo se muestran repositorios públicos recientes.", "GitHub devolvió permisos adicionales. Se rechazó el token de acceso.",
            "No hay una sesión local válida. Puedes volver a iniciar sesión.", "Se denegó la autorización en GitHub.", "La solicitud o la sesión ha caducado. Puedes volver a intentarlo.",
            "No se pudo usar el llavero. No se ha confirmado ninguna conexión.", "Este cliente de GitHub no admite la conexión mediante código de dispositivo.", "GitHub no está disponible temporalmente. No se ha verificado ninguna cuenta.",
            "GitHub ha devuelto una respuesta inesperada. No se ha verificado ninguna cuenta."
        ],
        "hi": [
            "सत्यापन जारी है…", "रद्द करें", "यह कोड github.com पर डालें। इसे साझा न करें और किसी अन्य व्यक्ति से मिला कोड न डालें।",
            "अनुमति देने के लिए github.com खोलें", "GitHub पहचान सत्यापित हुई", "स्थानीय सत्र की अवधि समाप्त हो गई।",
            "वापस", "GitHub पर अनुमतियाँ जाँचें", "मेरी सार्वजनिक रिपॉज़िटरी",
            "मेरी सार्वजनिक रिपॉज़िटरी लोड करें", "अभी रिपॉज़िटरी लोड नहीं हो सकीं।", "इस खाते के स्वामित्व में कोई सार्वजनिक रिपॉज़िटरी नहीं है।",
            "और लोड करें", "सिर्फ़ हाल की सार्वजनिक रिपॉज़िटरी दिखाई जा रही हैं।", "GitHub ने अतिरिक्त अनुमतियाँ लौटा दीं। एक्सेस टोकन अस्वीकार कर दिया गया।",
            "कोई मान्य स्थानीय सत्र नहीं है। आप फिर से साइन इन कर सकते हैं।", "GitHub पर अनुमति अस्वीकार हुई।", "अनुरोध या सत्र की अवधि समाप्त हो गई। आप फिर कोशिश कर सकते हैं।",
            "कीचेन का उपयोग नहीं हो सका। किसी कनेक्शन की पुष्टि नहीं हुई।", "इस GitHub क्लाइंट के लिए डिवाइस साइन-इन उपलब्ध नहीं है।", "GitHub अभी उपलब्ध नहीं है। किसी खाते का सत्यापन नहीं हुआ।",
            "GitHub से अनपेक्षित उत्तर मिला। किसी खाते का सत्यापन नहीं हुआ।"
        ],
        "id": [
            "Memverifikasi…", "Batal", "Masukkan kode ini di github.com. Jangan bagikan kode ini dan jangan gunakan kode yang dikirim orang lain.",
            "Buka github.com untuk memberikan otorisasi", "Identitas GitHub terverifikasi", "Sesi lokal sudah kedaluwarsa.",
            "Kembali", "Tinjau otorisasi di GitHub", "Repositori publik saya",
            "Muat repositori publik saya", "Repositori belum dapat dimuat saat ini.", "Akun ini tidak memiliki repositori publik.",
            "Muat lebih banyak", "Hanya repositori publik terbaru yang ditampilkan.", "GitHub mengembalikan izin tambahan. Token akses ditolak.",
            "Tidak ada sesi lokal yang valid. Anda dapat masuk lagi.", "Otorisasi ditolak di GitHub.", "Permintaan atau sesi kedaluwarsa. Anda dapat mencoba lagi.",
            "Rantai Kunci tidak dapat digunakan. Belum ada koneksi yang dikonfirmasi.", "Login dengan kode perangkat tidak tersedia untuk klien GitHub ini.", "GitHub tidak tersedia untuk sementara. Tidak ada akun yang terverifikasi.",
            "Respons GitHub tidak sesuai harapan. Tidak ada akun yang terverifikasi."
        ],
        "it": [
            "Verifica in corso…", "Annulla", "Inserisci questo codice su github.com. Non condividerlo e non inserire codici ricevuti da altri.",
            "Apri github.com per autorizzare", "Identità GitHub verificata", "La sessione locale è scaduta.",
            "Indietro", "Controlla le autorizzazioni su GitHub", "I miei repository pubblici",
            "Carica i miei repository pubblici", "Impossibile caricare i repository al momento.", "Questo account non possiede repository pubblici.",
            "Carica altri risultati", "Sono mostrati solo i repository pubblici recenti.", "GitHub ha restituito permessi aggiuntivi. Il token di accesso è stato rifiutato.",
            "Nessuna sessione locale valida. Puoi accedere di nuovo.", "Autorizzazione negata su GitHub.", "La richiesta o la sessione è scaduta. Puoi riprovare.",
            "Impossibile usare il portachiavi. Nessuna connessione è stata confermata.", "L’accesso tramite codice dispositivo non è disponibile per questo client GitHub.", "GitHub è temporaneamente non disponibile. Nessun account è stato verificato.",
            "Risposta imprevista da GitHub. Nessun account è stato verificato."
        ],
        "ja": [
            "確認中…", "キャンセル", "このコードを github.com で入力してください。他の人と共有せず、他人から送られたコードは入力しないでください。",
            "github.com を開いて承認", "GitHub の本人識別情報を確認しました", "ローカルセッションの有効期限が切れました。",
            "戻る", "GitHub で承認内容を確認", "自分の公開リポジトリ",
            "自分の公開リポジトリを読み込む", "現在リポジトリを読み込めません。", "このアカウントが所有する公開リポジトリはありません。",
            "さらに表示", "最近の公開リポジトリのみを表示しています。", "GitHub から追加の権限が返されたため、アクセストークンを拒否しました。",
            "有効なローカルセッションがありません。再度サインインできます。", "GitHub で承認が拒否されました。", "リクエストまたはセッションの有効期限が切れました。再試行できます。",
            "キーチェーンを使用できませんでした。接続は確認されていません。", "この GitHub クライアントではデバイスコードによるサインインを利用できません。", "現在 GitHub を利用できません。アカウントは確認されていません。",
            "GitHub から予期しない応答がありました。アカウントは確認されていません。"
        ],
        "ko": [
            "확인 중…", "취소", "이 코드는 github.com에 입력하세요. 코드를 공유하거나 다른 사람이 보낸 코드를 입력하지 마세요.",
            "승인하려면 github.com 열기", "GitHub 사용자 확인 완료", "로컬 세션이 만료되었습니다.",
            "뒤로", "GitHub에서 승인 내역 확인", "내 공개 저장소",
            "내 공개 저장소 불러오기", "지금은 저장소를 불러올 수 없습니다.", "이 계정이 소유한 공개 저장소가 없습니다.",
            "더 불러오기", "최근 공개 저장소만 표시됩니다.", "GitHub에서 추가 권한을 반환했습니다. 액세스 토큰이 거부되었습니다.",
            "유효한 로컬 세션이 없습니다. 다시 로그인할 수 있습니다.", "GitHub에서 승인을 거부했습니다.", "요청 또는 세션이 만료되었습니다. 다시 시도할 수 있습니다.",
            "키체인을 사용할 수 없습니다. 연결이 확인되지 않았습니다.", "이 GitHub 클라이언트는 기기 코드 로그인을 지원하지 않습니다.", "GitHub를 일시적으로 사용할 수 없습니다. 확인된 계정이 없습니다.",
            "GitHub가 예상과 다른 응답을 반환했습니다. 확인된 계정이 없습니다."
        ],
        "nl": [
            "Bezig met controleren…", "Annuleren", "Voer deze code in op github.com. Deel de code niet en voer geen code in die iemand anders je heeft gestuurd.",
            "Open github.com om toestemming te geven", "GitHub-identiteit bevestigd", "De lokale sessie is verlopen.",
            "Terug", "Machtigingen op GitHub controleren", "Mijn openbare repositories",
            "Mijn openbare repositories laden", "Repositories konden nu niet worden geladen.", "Dit account is geen eigenaar van openbare repositories.",
            "Meer laden", "Alleen recente openbare repositories worden getoond.", "GitHub gaf extra machtigingen terug. Het toegangstoken is geweigerd.",
            "Er is geen geldige lokale sessie. Je kunt je opnieuw aanmelden.", "De machtiging is op GitHub geweigerd.", "De aanvraag of sessie is verlopen. Je kunt het opnieuw proberen.",
            "De sleutelhanger kon niet worden gebruikt. Er is geen verbinding bevestigd.", "Aanmelden met een apparaatcode is niet beschikbaar voor deze GitHub-client.", "GitHub is tijdelijk niet beschikbaar. Er is geen account geverifieerd.",
            "Onverwachte reactie van GitHub. Er is geen account geverifieerd."
        ],
        "pt": [
            "A verificar…", "Cancelar", "Introduz este código em github.com. Não o partilhes nem introduzas códigos enviados por outra pessoa.",
            "Abrir github.com para autorizar", "Identidade GitHub verificada", "A sessão local expirou.",
            "Voltar", "Rever autorizações no GitHub", "Os meus repositórios públicos",
            "Carregar os meus repositórios públicos", "Não foi possível carregar os repositórios neste momento.", "Esta conta não é proprietária de nenhum repositório público.",
            "Carregar mais", "São apresentados apenas repositórios públicos recentes.", "O GitHub devolveu permissões adicionais. O token de acesso foi rejeitado.",
            "Não há uma sessão local válida. Podes voltar a iniciar sessão.", "A autorização foi recusada no GitHub.", "O pedido ou a sessão expirou. Podes tentar novamente.",
            "Não foi possível utilizar o porta-chaves. Não foi confirmada nenhuma ligação.", "O início de sessão por código de dispositivo não está disponível para este cliente GitHub.", "O GitHub está temporariamente indisponível. Nenhuma conta foi verificada.",
            "Resposta inesperada do GitHub. Nenhuma conta foi verificada."
        ],
        "ru": [
            "Проверка…", "Отмена", "Введите этот код на github.com. Не сообщайте его другим и не вводите коды, присланные кем-либо ещё.",
            "Открыть github.com для авторизации", "Личность пользователя GitHub подтверждена", "Срок действия локального сеанса истёк.",
            "Назад", "Проверить авторизации на GitHub", "Мои публичные репозитории",
            "Загрузить мои публичные репозитории", "Сейчас не удалось загрузить репозитории.", "У этой учётной записи нет собственных публичных репозиториев.",
            "Загрузить ещё", "Показаны только недавние публичные репозитории.", "GitHub вернул дополнительные разрешения. Токен доступа отклонён.",
            "Нет действующего локального сеанса. Вы можете войти снова.", "Авторизация на GitHub отклонена.", "Срок действия запроса или сеанса истёк. Попробуйте ещё раз.",
            "Не удалось использовать связку ключей. Подключение не подтверждено.", "Вход по коду устройства недоступен для этого клиента GitHub.", "GitHub временно недоступен. Ни одна учётная запись не проверена.",
            "Неожиданный ответ GitHub. Ни одна учётная запись не проверена."
        ],
        "tr": [
            "Doğrulanıyor…", "İptal", "Bu kodu github.com’da gir. Kodu paylaşma ve başkasının gönderdiği bir kodu girme.",
            "Yetki vermek için github.com’u aç", "GitHub kimliği doğrulandı", "Yerel oturumun süresi doldu.",
            "Geri", "GitHub’daki yetkileri gözden geçir", "Herkese açık depolarım",
            "Herkese açık depolarımı yükle", "Depolar şu anda yüklenemedi.", "Bu hesabın sahip olduğu herkese açık depo yok.",
            "Daha fazla yükle", "Yalnızca yakın tarihli herkese açık depolar gösteriliyor.", "GitHub ek izinler döndürdü. Erişim belirteci reddedildi.",
            "Geçerli yerel oturum yok. Yeniden giriş yapabilirsin.", "GitHub’da yetkilendirme reddedildi.", "İsteğin veya oturumun süresi doldu. Yeniden deneyebilirsin.",
            "Anahtar Zinciri kullanılamadı. Bağlantı doğrulanmadı.", "Bu GitHub istemcisinde cihaz koduyla giriş kullanılamıyor.", "GitHub geçici olarak kullanılamıyor. Hiçbir hesap doğrulanmadı.",
            "GitHub beklenmedik bir yanıt verdi. Hiçbir hesap doğrulanmadı."
        ],
        "vi": [
            "Đang xác minh…", "Huỷ", "Nhập mã này trên github.com. Đừng chia sẻ mã và đừng nhập mã do người khác gửi.",
            "Mở github.com để cấp quyền", "Đã xác minh danh tính GitHub", "Phiên cục bộ đã hết hạn.",
            "Quay lại", "Xem lại quyền đã cấp trên GitHub", "Kho công khai của tôi",
            "Tải các kho công khai của tôi", "Hiện không thể tải danh sách kho.", "Tài khoản này không sở hữu kho công khai nào.",
            "Tải thêm", "Chỉ hiển thị các kho công khai gần đây.", "GitHub đã trả về quyền bổ sung. Mã truy cập đã bị từ chối.",
            "Không có phiên cục bộ hợp lệ. Bạn có thể đăng nhập lại.", "Yêu cầu cấp quyền đã bị từ chối trên GitHub.", "Yêu cầu hoặc phiên đã hết hạn. Bạn có thể thử lại.",
            "Không thể sử dụng Chuỗi khóa. Chưa xác nhận kết nối nào.", "Ứng dụng khách GitHub này không hỗ trợ đăng nhập bằng mã thiết bị.", "GitHub tạm thời không khả dụng. Chưa xác minh tài khoản nào.",
            "GitHub trả về phản hồi không mong đợi. Chưa xác minh tài khoản nào."
        ],
        "zh-Hans": [
            "正在验证…", "取消", "请在 github.com 输入此代码。不要分享代码，也不要输入他人发给你的代码。",
            "打开 github.com 进行授权", "已验证 GitHub 身份", "本机会话已过期。",
            "返回", "在 GitHub 上检查授权", "我的公开仓库",
            "加载我的公开仓库", "暂时无法加载仓库。", "此账户没有自己拥有的公开仓库。",
            "加载更多", "仅显示近期的公开仓库。", "GitHub 返回了额外权限。访问令牌已被拒绝。",
            "没有有效的本机会话。你可以重新登录。", "GitHub 上的授权已被拒绝。", "请求或会话已过期。你可以重试。",
            "无法使用钥匙串。尚未确认任何连接。", "此 GitHub 客户端不支持使用设备代码登录。", "GitHub 暂时不可用，未验证任何账户。",
            "GitHub 返回了意外响应，未验证任何账户。"
        ],
    ]
}
