enum NativeProfileCopy {
    enum Key: Int, CaseIterable {
        case title, localOnly, name, goal, unreadable, save, saved, remove, confirmRemoval, confirm, github
    }

    static func text(_ key: Key, _ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    static var supportedLocales: Set<String> { Set(labels.keys) }

    private static let labels: [String: [String]] = [
        "fr": ["Profil local", "Ce profil reste sur cet appareil. Ce n’est pas un compte.", "Nom d’affichage", "Objectif de travail", "Le profil est illisible. Rien n’a été modifié.", "Enregistrer le profil", "Profil local enregistré.", "Retirer le profil de cet appareil", "Retirer uniquement le profil local ?", "Retirer le profil", "Identité GitHub"],
        "en": ["Local profile", "This profile stays on this device. It is not an account.", "Display name", "Work goal", "The profile could not be read. Nothing was changed.", "Save profile", "Local profile saved.", "Remove profile from this device", "Remove only the local profile?", "Remove profile", "GitHub identity"],
        "ar": ["الملف الشخصي المحلي", "يبقى هذا الملف على هذا الجهاز. وهو ليس حسابًا.", "اسم العرض", "هدف العمل", "تعذّرت قراءة الملف. لم يتغير شيء.", "حفظ الملف الشخصي", "تم حفظ الملف المحلي.", "إزالة الملف من هذا الجهاز", "هل تريد إزالة الملف المحلي فقط؟", "إزالة الملف", "هوية GitHub"],
        "de": ["Lokales Profil", "Dieses Profil bleibt auf diesem Gerät. Es ist kein Konto.", "Anzeigename", "Arbeitsziel", "Das Profil konnte nicht gelesen werden. Nichts wurde geändert.", "Profil speichern", "Lokales Profil gespeichert.", "Profil von diesem Gerät entfernen", "Nur das lokale Profil entfernen?", "Profil entfernen", "GitHub-Identität"],
        "es": ["Perfil local", "Este perfil se queda en este dispositivo. No es una cuenta.", "Nombre visible", "Objetivo de trabajo", "No se pudo leer el perfil. No se ha modificado nada.", "Guardar perfil", "Perfil local guardado.", "Quitar el perfil de este dispositivo", "¿Quitar solo el perfil local?", "Quitar perfil", "Identidad de GitHub"],
        "hi": ["स्थानीय प्रोफ़ाइल", "यह प्रोफ़ाइल इसी डिवाइस पर रहती है। यह कोई खाता नहीं है।", "दिखने वाला नाम", "काम का लक्ष्य", "प्रोफ़ाइल पढ़ी नहीं जा सकी। कुछ नहीं बदला गया।", "प्रोफ़ाइल सहेजें", "स्थानीय प्रोफ़ाइल सहेजी गई।", "इस डिवाइस से प्रोफ़ाइल हटाएँ", "केवल स्थानीय प्रोफ़ाइल हटाएँ?", "प्रोफ़ाइल हटाएँ", "GitHub पहचान"],
        "id": ["Profil lokal", "Profil ini tetap berada di perangkat ini. Ini bukan akun.", "Nama tampilan", "Tujuan kerja", "Profil tidak dapat dibaca. Tidak ada perubahan.", "Simpan profil", "Profil lokal disimpan.", "Hapus profil dari perangkat ini", "Hapus hanya profil lokal?", "Hapus profil", "Identitas GitHub"],
        "it": ["Profilo locale", "Il profilo rimane su questo dispositivo. Non è un account.", "Nome visualizzato", "Obiettivo di lavoro", "Impossibile leggere il profilo. Nessuna modifica apportata.", "Salva profilo", "Profilo locale salvato.", "Rimuovi il profilo dal dispositivo", "Rimuovere solo il profilo locale?", "Rimuovi profilo", "Identità GitHub"],
        "ja": ["ローカルプロフィール", "このプロフィールは端末内に保存されます。アカウントではありません。", "表示名", "作業目標", "プロフィールを読み込めませんでした。変更はありません。", "プロフィールを保存", "ローカルプロフィールを保存しました。", "この端末からプロフィールを削除", "ローカルプロフィールだけを削除しますか？", "プロフィールを削除", "GitHub の ID"],
        "ko": ["로컬 프로필", "이 프로필은 이 기기에만 저장됩니다. 계정이 아닙니다.", "표시 이름", "작업 목표", "프로필을 읽을 수 없습니다. 변경된 내용은 없습니다.", "프로필 저장", "로컬 프로필을 저장했습니다.", "이 기기에서 프로필 삭제", "로컬 프로필만 삭제할까요?", "프로필 삭제", "GitHub 계정 정보"],
        "nl": ["Lokaal profiel", "Dit profiel blijft op dit apparaat. Het is geen account.", "Weergavenaam", "Werkdoel", "Het profiel kon niet worden gelezen. Er is niets gewijzigd.", "Profiel opslaan", "Lokaal profiel opgeslagen.", "Profiel van dit apparaat verwijderen", "Alleen het lokale profiel verwijderen?", "Profiel verwijderen", "GitHub-identiteit"],
        "pt": ["Perfil local", "Este perfil fica neste dispositivo. Não é uma conta.", "Nome de apresentação", "Objetivo de trabalho", "Não foi possível ler o perfil. Nada foi alterado.", "Guardar perfil", "Perfil local guardado.", "Remover o perfil deste dispositivo", "Remover apenas o perfil local?", "Remover perfil", "Identidade GitHub"],
        "ru": ["Локальный профиль", "Этот профиль хранится на этом устройстве. Это не учётная запись.", "Отображаемое имя", "Рабочая цель", "Не удалось прочитать профиль. Ничего не изменилось.", "Сохранить профиль", "Локальный профиль сохранён.", "Удалить профиль с этого устройства", "Удалить только локальный профиль?", "Удалить профиль", "Профиль GitHub"],
        "tr": ["Yerel profil", "Bu profil bu cihazda kalır. Hesap değildir.", "Görünen ad", "Çalışma hedefi", "Profil okunamadı. Hiçbir şey değiştirilmedi.", "Profili kaydet", "Yerel profil kaydedildi.", "Profili bu cihazdan kaldır", "Yalnızca yerel profil kaldırılsın mı?", "Profili kaldır", "GitHub kimliği"],
        "vi": ["Hồ sơ cục bộ", "Hồ sơ này chỉ lưu trên thiết bị. Đây không phải là tài khoản.", "Tên hiển thị", "Mục tiêu công việc", "Không thể đọc hồ sơ. Không có thay đổi nào.", "Lưu hồ sơ", "Đã lưu hồ sơ cục bộ.", "Xóa hồ sơ khỏi thiết bị này", "Chỉ xóa hồ sơ cục bộ?", "Xóa hồ sơ", "Danh tính GitHub"],
        "zh-Hans": ["本地个人资料", "此资料仅保存在本机，不是账户。", "显示名称", "工作目标", "无法读取资料，未作任何修改。", "保存资料", "本地资料已保存。", "从本机移除资料", "仅移除本地资料？", "移除资料", "GitHub 身份"]
    ]
}
