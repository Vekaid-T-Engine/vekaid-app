import SwiftUI

/// The user's own profile (owner directive, §6: beginner, student, technician, developer, IT
/// professional, moving into cybersecurity). Optional, stored on this device only, inside the
/// active account space (`NativeAccounts.personalKeys`). It changes which existing screens Home
/// suggests first; it never unlocks, hides or creates a module.
enum NativeLearnerProfile: String, CaseIterable, Identifiable {
    case beginner, student, technician, developer, itPro, cyberSwitch

    static let storageKey = "vekaid.native.learnerProfile.v1"
    var id: String { rawValue }

    /// Unknown or empty stored values mean "no profile", never a guess.
    static func stored(_ raw: String) -> Self? { Self(rawValue: raw) }

    /// Client screens only (perimeter A): none of them is an internal command.
    enum Suggestion: String, CaseIterable {
        case academy, academySecurity, certifications, missions, release, live, briefing

        func title(_ language: NativeShellLocale) -> String {
            switch self {
            case .academySecurity: NativeOnboarding.title(.cybersecurity, locale: language.identifier)
            case .academy: NativeCommand.academy.title(language)
            case .certifications: NativeCommand.certifications.title(language)
            case .missions: NativeCommand.missions.title(language)
            case .release: NativeCommand.release.title(language)
            case .live: NativeOnboarding.title(.computer, locale: language.identifier)
            case .briefing: NativeCommand.briefing.title(language)
            }
        }

        var icon: String {
            switch self {
            case .academy: "graduationcap"
            case .academySecurity: "shield.lefthalf.filled"
            case .certifications: "rosette"
            case .missions: "checklist"
            case .release: "shippingbox"
            case .live: "antenna.radiowaves.left.and.right"
            case .briefing: "newspaper"
            }
        }

        /// The command that reaches the same screen; `academySecurity` is the Academy with the
        /// cybersecurity lessons first, as chosen from onboarding.
        var command: NativeCommand {
            switch self {
            case .academy, .academySecurity: .academy
            case .certifications: .certifications
            case .missions: .missions
            case .release: .release
            case .live: .live
            case .briefing: .briefing
            }
        }
    }

    /// Three suggestions per profile, most useful first.
    var suggestions: [Suggestion] {
        switch self {
        case .beginner: [.academy, .briefing, .missions]
        case .student: [.academy, .certifications, .release]
        case .technician: [.live, .academy, .missions]
        case .developer: [.release, .missions, .academySecurity]
        case .itPro: [.live, .academySecurity, .certifications]
        case .cyberSwitch: [.academySecurity, .certifications, .briefing]
        }
    }

    var icon: String {
        switch self {
        case .beginner: "leaf"
        case .student: "book"
        case .technician: "wrench.and.screwdriver"
        case .developer: "chevron.left.forwardslash.chevron.right"
        case .itPro: "server.rack"
        case .cyberSwitch: "shield.lefthalf.filled"
        }
    }

    func name(_ locale: String) -> String {
        NativeLearnerProfileCopy.row(locale)[NativeLearnerProfileCopy.Key.allCases.count + Self.allCases.firstIndex(of: self)!]
    }
}

enum NativeLearnerProfileCopy {
    enum Key: Int, CaseIterable { case forYou, prompt, privacy, change }

    static func text(_ key: Key, _ locale: String) -> String { row(locale)[key.rawValue] }

    static func row(_ locale: String) -> [String] { rows[locale] ?? rows["fr"]! }

    static func isComplete(_ locale: String) -> Bool {
        guard let row = rows[locale], row.count == Key.allCases.count + NativeLearnerProfile.allCases.count else { return false }
        return row.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    // forYou, prompt, privacy, change, then the six profiles in declaration order.
    private static let rows: [String: [String]] = [
        "fr": ["Pour vous", "Quel profil vous ressemble ?",
               "Facultatif. Il adapte ces suggestions et reste sur cet appareil.", "Changer de profil",
               "Débutant", "Étudiant", "Technicien", "Développeur", "Professionnel IT", "Reconversion cybersécurité"],
        "en": ["For you", "Which profile sounds like you?",
               "Optional. It tailors these suggestions and stays on this device.", "Change profile",
               "Beginner", "Student", "Technician", "Developer", "IT professional", "Moving into cybersecurity"],
        "ar": ["من أجلك", "أي ملف يشبهك؟",
               "اختياري. يكيّف هذه الاقتراحات ويبقى على هذا الجهاز.", "تغيير الملف",
               "مبتدئ", "طالب", "فني", "مطوّر", "محترف تقنية معلومات", "التحول إلى الأمن السيبراني"],
        "de": ["Für dich", "Welches Profil passt zu dir?",
               "Optional. Es passt diese Vorschläge an und bleibt auf diesem Gerät.", "Profil ändern",
               "Einsteiger", "Studierende", "Techniker", "Entwickler", "IT-Profi", "Quereinstieg Cybersicherheit"],
        "es": ["Para ti", "¿Qué perfil se parece a ti?",
               "Opcional. Adapta estas sugerencias y se queda en este dispositivo.", "Cambiar de perfil",
               "Principiante", "Estudiante", "Técnico", "Desarrollador", "Profesional de TI", "Reconversión a ciberseguridad"],
        "hi": ["आपके लिए", "कौन-सी प्रोफ़ाइल आप जैसी है?",
               "वैकल्पिक। यह इन सुझावों को आपके अनुसार ढालती है और इसी डिवाइस पर रहती है।", "प्रोफ़ाइल बदलें",
               "शुरुआती", "छात्र", "तकनीशियन", "डेवलपर", "आईटी पेशेवर", "साइबर सुरक्षा में करियर बदलाव"],
        "id": ["Untuk Anda", "Profil mana yang paling sesuai dengan Anda?",
               "Opsional. Profil ini menyesuaikan saran dan tetap di perangkat ini.", "Ganti profil",
               "Pemula", "Pelajar", "Teknisi", "Pengembang", "Profesional TI", "Beralih ke keamanan siber"],
        "it": ["Per te", "Quale profilo ti somiglia?",
               "Facoltativo. Adatta questi suggerimenti e resta su questo dispositivo.", "Cambia profilo",
               "Principiante", "Studente", "Tecnico", "Sviluppatore", "Professionista IT", "Riconversione alla cybersicurezza"],
        "ja": ["あなたへのおすすめ", "あなたに近いプロフィールは？",
               "任意です。おすすめを調整し、このデバイスにのみ保存されます。", "プロフィールを変更",
               "初心者", "学生", "技術者", "開発者", "IT プロフェッショナル", "サイバーセキュリティへの転職"],
        "ko": ["맞춤 추천", "어떤 프로필이 나와 비슷한가요?",
               "선택 사항입니다. 추천을 맞춤화하며 이 기기에만 저장됩니다.", "프로필 변경",
               "입문자", "학생", "기술자", "개발자", "IT 전문가", "사이버 보안으로 전환"],
        "nl": ["Voor jou", "Welk profiel past bij jou?",
               "Optioneel. Het past deze suggesties aan en blijft op dit apparaat.", "Profiel wijzigen",
               "Beginner", "Student", "Technicus", "Ontwikkelaar", "IT-professional", "Omscholing naar cybersecurity"],
        "pt": ["Para você", "Qual perfil combina com você?",
               "Opcional. Ajusta estas sugestões e fica neste dispositivo.", "Mudar de perfil",
               "Iniciante", "Estudante", "Técnico", "Desenvolvedor", "Profissional de TI", "Transição para cibersegurança"],
        "ru": ["Для вас", "Какой профиль вам ближе?",
               "Необязательно. Профиль настраивает эти подсказки и хранится только на этом устройстве.", "Сменить профиль",
               "Новичок", "Студент", "Техник", "Разработчик", "ИТ-специалист", "Переход в кибербезопасность"],
        "tr": ["Sizin için", "Hangi profil size benziyor?",
               "İsteğe bağlı. Bu önerileri uyarlar ve bu cihazda kalır.", "Profili değiştir",
               "Yeni başlayan", "Öğrenci", "Teknisyen", "Geliştirici", "BT uzmanı", "Siber güvenliğe geçiş"],
        "vi": ["Dành cho bạn", "Hồ sơ nào giống bạn nhất?",
               "Không bắt buộc. Hồ sơ điều chỉnh các gợi ý này và chỉ lưu trên thiết bị này.", "Đổi hồ sơ",
               "Người mới bắt đầu", "Sinh viên", "Kỹ thuật viên", "Lập trình viên", "Chuyên gia CNTT", "Chuyển sang an ninh mạng"],
        "zh-Hans": ["为你推荐", "哪种身份最像你？",
                    "可选。它会调整这些建议，并只保存在本设备上。", "更改身份",
                    "初学者", "学生", "技术员", "开发者", "IT 专业人员", "转行网络安全"]
    ]
}

/// Home panel: asks for a profile once (optional), then shows three suggestions that open
/// existing client screens.
struct NativeForYouPanel: View {
    let language: NativeShellLocale
    let open: (NativeLearnerProfile.Suggestion) -> Void

    @AppStorage private var stored: String
    @State private var choosing = false

    init(language: NativeShellLocale, open: @escaping (NativeLearnerProfile.Suggestion) -> Void) {
        self.language = language
        self.open = open
        _stored = AppStorage(wrappedValue: "", NativeAccounts.storageKey(NativeLearnerProfile.storageKey))
    }

    private func t(_ key: NativeLearnerProfileCopy.Key) -> String { NativeLearnerProfileCopy.text(key, language.identifier) }

    private func choice(_ profile: NativeLearnerProfile) -> some View {
        Button {
            stored = profile.rawValue
            choosing = false
        } label: {
            Label(profile.name(language.identifier), systemImage: profile.icon)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, 10)
                .background(VEKAIDTheme.ink.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("native-for-you-choose-\(profile.rawValue)")
    }

    var body: some View {
        VEKAIDPanel(.quiet) {
            VStack(alignment: .leading, spacing: 12) {
                if let profile = NativeLearnerProfile.stored(stored), !choosing {
                    Text(t(.forYou) + " · " + profile.name(language.identifier))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("native-for-you-title")
                    ForEach(profile.suggestions, id: \.self) { suggestion in
                        Button { open(suggestion) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: suggestion.icon).foregroundStyle(VEKAIDTheme.muted)
                                    .frame(width: 22).accessibilityHidden(true)
                                Text(suggestion.title(language)).multilineTextAlignment(.leading)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                                    .foregroundStyle(VEKAIDTheme.muted).accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native-for-you-open-\(suggestion.rawValue)")
                    }
                    Button(t(.change)) { choosing = true }
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("native-for-you-change")
                } else {
                    Text(t(.prompt)).font(.headline).accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("native-for-you-prompt")
                    Text(t(.privacy)).font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                    // Not lazy: the six choices always exist for VoiceOver and UI tests, even when the
                    // panel is partly below the fold (a LazyVGrid did not create them off screen).
                    Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
                        ForEach(Array(stride(from: 0, to: NativeLearnerProfile.allCases.count, by: 2)), id: \.self) { start in
                            GridRow {
                                ForEach(Array(NativeLearnerProfile.allCases[start..<min(start + 2, NativeLearnerProfile.allCases.count)])) { profile in
                                    choice(profile)
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
