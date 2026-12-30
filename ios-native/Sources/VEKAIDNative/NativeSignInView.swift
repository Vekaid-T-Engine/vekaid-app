import AuthenticationServices
import SwiftUI
#if os(iOS)
import UIKit
#endif

/// The sign-in screen: Apple's own button, Google, and the guest path, in that order (HIG,
/// Sign in with Apple; App Review 4.8). A provider that this build cannot really use is shown
/// as not enabled and cannot be tapped: no simulated sign-in.
struct NativeSignInView: View {
    enum Mode: Hashable, Identifiable {
        case signIn, createAccount
        var id: Self { self }
    }

    let language: NativeShellLocale
    /// "Create account" and "Sign in" open the same honest screen with its own title and the
    /// email form in the matching mode.
    var mode: Mode = .signIn
    var startup = false
    var changeMode: ((Mode) -> Void)? = nil
    /// True when an account was opened; false when the user went on as a guest or closed.
    let done: (Bool) -> Void

    @StateObject private var session = NativeAccountSession()
    @State private var attachGuestData = false
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var appeared = false
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.colorSchemeContrast) private var systemContrast

    private func text(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    // Respect official provider controls. Only one available provider receives the strong
    // treatment; if none can authenticate, the real working guest path is the primary CTA.
    private var orderedProviders: [NativeAccounts.Provider] {
        NativeAccounts.signInPresentationOrder(session.available)
    }

    private var primaryProvider: NativeAccounts.Provider? { orderedProviders.first }

    private var guestButton: some View {
        Button {
            done(false)
        } label: {
            Text(text(.guestContinue)).frame(maxWidth: .infinity)
        }
        .vekaidSystemAction(emphasis: primaryProvider == nil ? .primary : .quiet)
        .accessibilityIdentifier("native-signin-guest")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    if startup {
                        Button {
                            changeMode?(mode == .signIn ? .createAccount : .signIn)
                        } label: {
                            Text(mode == .signIn ? text(.createAccount) : text(.signInAction))
                                .font(.subheadline.weight(.semibold))
                                .frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("native-entry-switch-mode")
                    }
                    if primaryProvider == nil {
                        emailButton
                        guestButton
                        inactive(text(.emailServiceInactive), id: "native-signin-email-inactive")
                    }
                    if primaryProvider != nil {
                        providers
                        // Keep guest migration explicit without making it the main welcome action.
                        Toggle(text(.attachData), isOn: $attachGuestData)
                            .font(.subheadline)
                            .tint(VEKAIDTheme.accent)
                            .disabled(session.phase == .working)
                            .accessibilityIdentifier("native-signin-attach")
                        if session.isAvailable(.apple) || session.isAvailable(.google) {
                            Text(verbatim: NativeProviderPrivacyCopy.text(language.identifier))
                                .font(.footnote)
                                .foregroundStyle(VEKAIDTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("native-signin-provider-privacy")
                        }
                        guestButton
                    }
                    if session.phase == .failed {
                        Label(text(.signInFailed), systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(VEKAIDTheme.ink)
                            .accessibilityIdentifier("native-signin-failed")
                    }
                    if session.isAvailable(.email) {
                        Text(text(.signInPrivacy))
                            .font(.footnote)
                            .foregroundStyle(VEKAIDTheme.muted)
                    }
                    if orderedProviders.count < 4 {
                        DisclosureGroup(NativeAuthCopy.text(.otherSignInOptions, language.identifier)) {
                            inactiveProviders
                        }
                        .tint(VEKAIDTheme.muted)
                    }
                }
                .padding(VEKAIDTheme.pageInset)
                .padding(.vertical, 8)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared || systemReduceMotion || appReduceMotion ? 0 : 16)
            }
            // A sheet floats above the app: the top elevation, opaque, so the system's
            // Reduce Transparency setting changes nothing here.
            .background { NativeWelcomeBackdrop(animated: !systemReduceMotion && !appReduceMotion) }
            .navigationTitle(startup ? "" : (mode == .createAccount ? text(.createAccount) : text(.signInTitle)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !startup {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(text(.cancel)) { done(false) }
                            .accessibilityIdentifier("native-signin-close")
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.9)) {
                appeared = true
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(LinearGradient(colors: [Color.white.opacity(0.085), Color.white.opacity(0.015)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.11), lineWidth: 1) }
                HStack(spacing: 16) {
                    VEKAIDMark()
                        .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 60 * 18 / 160, lineCap: .round, lineJoin: .round))
                        .frame(width: 60, height: 60)
                        .accessibilityHidden(true)
                    Text("VEKAID")
                        .font(.title2.weight(.semibold)).tracking(4)
                        .foregroundStyle(VEKAIDTheme.ink)
                    Spacer(minLength: 0)
                }.padding(20)
            }
            if startup {
                Text(NativeAuthCopy.text(mode == .createAccount ? .welcomeVekaidTitle : .welcomeBackTitle, language.identifier))
                    .font(.largeTitle.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native-signin-title")
            }
            Text(text(.signInSubtitle))
                .font(.body)
                .foregroundStyle(VEKAIDTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var providers: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(orderedProviders, id: \.self) { provider in
                switch provider {
                case .apple: appleButton
                case .google: googleButton
                case .email: emailButton
                case .github: githubButton
                }
            }
        }
        .disabled(session.phase == .working)
    }

    private var inactiveProviders: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Guest is above all unavailable controls. Preserve the existing
            // informational email screen and honest disabled-provider explanations.
            if primaryProvider != nil && !session.isAvailable(.email) {
                emailButton
                inactive(text(.emailServiceInactive), id: "native-signin-email-inactive")
            }
            if !session.isAvailable(.apple) {
                appleButton
                inactive(text(.appleInactive), id: "native-signin-apple-inactive")
            }
            if !session.isAvailable(.google) {
                googleButton
                inactive(text(.googleInactive), id: "native-signin-google-inactive")
            }
            if !session.isAvailable(.github) {
                githubButton
                inactive(text(.githubInactive), id: "native-signin-github-inactive")
            }
        }
        .disabled(session.phase == .working)
    }

    /// GitHub's Device Flow (GitHubAuthView); the identity GitHub's API confirms becomes the
    /// account's link. Optional: VEKAID never depends on GitHub to work.
    @ViewBuilder private var githubButton: some View {
        if session.isAvailable(.github) {
            NavigationLink {
                GitHubAuthView(language: language) { identity in
                    if session.completeGitHub(identity, attachGuestData: attachGuestData) { done(true) }
                }
            } label: {
                providerLabel(text(.githubContinue), icon: "chevron.left.forwardslash.chevron.right",
                              primary: primaryProvider == .github)
            }
            .accessibilityIdentifier("native-signin-github")
        } else {
            providerLabel(text(.githubContinue), icon: "chevron.left.forwardslash.chevron.right")
                .opacity(0.42)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native-signin-github")
        }
    }

    /// Email: always reachable, so creating an account is obvious; the form itself says when the
    /// account service is not configured in this build.
    private var emailButton: some View {
        NavigationLink {
            NativeEmailAuthView(language: language, session: session, mode: mode,
                                attachGuestData: attachGuestData) { done(true) }
        } label: { providerLabel(text(.emailContinue), icon: "envelope", primary: primaryProvider == .email) }
        .accessibilityIdentifier("native-signin-email")
    }

    private func providerLabel(_ title: String, icon: String, primary: Bool = false) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).accessibilityHidden(true)
            Text(title).font(primary ? .body.weight(.semibold) : .subheadline.weight(.semibold))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            if primary { Image(systemName: "arrow.forward").accessibilityHidden(true) }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, primary ? 12 : 8)
        .frame(maxWidth: .infinity, minHeight: primary ? 56 : 48)
        .foregroundStyle(primary && (appContrast || systemContrast == .increased) ? VEKAIDTheme.onPaper : VEKAIDTheme.ink)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(primary ? (appContrast || systemContrast == .increased ? VEKAIDTheme.paper : VEKAIDTheme.primaryAction)
                          : VEKAIDTheme.Elevation.primary.color))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(primary ? (appContrast || systemContrast == .increased ? VEKAIDTheme.onPaper : VEKAIDTheme.accessibleAccent).opacity(0.65) : Color.white.opacity(0.22)))
    }

    static func providerName(_ provider: NativeAccounts.Provider, _ language: NativeShellLocale) -> String {
        switch provider {
        case .apple: "Apple"
        case .google: "Google"
        case .github: "GitHub"
        case .email: NativeCommerceCopy.text(.emailLabel, language.identifier)
        }
    }

    /// Apple's own control. Without the Sign in with Apple entitlement (paid Apple Developer
    /// Program) it is visible for orientation but disabled, with the reason under it.
    private var appleButton: some View {
        let enabled = session.isAvailable(.apple)
        return SignInWithAppleButton(mode == .createAccount ? .signUp : .signIn) { request in
            request.requestedScopes = []   // only the stable user identifier
        } onCompletion: { result in
            if session.completeApple(result, attachGuestData: attachGuestData) { done(true) }
        }
        .signInWithAppleButtonStyle(.white)
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .disabled(!enabled || session.phase == .working)
        .opacity(enabled ? 1 : 0.26)
        .accessibilityIdentifier("native-signin-apple")
    }

    #if os(iOS)
    // Original 54x54 PNG from GoogleSignIn-iOS (Google), displayed at 18 pt without tint.
    // https://github.com/google/GoogleSignIn-iOS/blob/e4e0bb27a7622c07f03da2ae714653b39246483b/GoogleSignIn/Sources/Resources/google%403x.png
    private static let googleMark: UIImage? = {
        let png = """
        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
        MiswMDowMJtgMgcAAAAASUVORK5CYII=
        """
        guard let data = Data(base64Encoded: png, options: .ignoreUnknownCharacters) else { return nil }
        return UIImage(data: data, scale: 3)
    }()
    #endif

    private var googleButton: some View {
        let enabled = session.isAvailable(.google) && session.phase != .working
        let primary = primaryProvider == .google
        return Button {
            Task { if await session.signInWithGoogle(attachGuestData: attachGuestData) { done(true) } }
        } label: {
            HStack(spacing: 10) {
                if session.phase == .working {
                    ProgressView().tint(Color.black)
                } else {
                    #if os(iOS)
                    if let logo = Self.googleMark {
                        Image(uiImage: logo).renderingMode(.original).resizable().scaledToFit()
                            .frame(width: 18, height: 18).accessibilityHidden(true)
                    }
                    #endif
                }
                Text(text(.googleContinue)).font(primary ? .body.weight(.semibold) : .subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: primary ? 56 : 48)
            .foregroundStyle(Color.black.opacity(0.87))
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.gray))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(session.isAvailable(.google) ? 1 : 0.42)
        .accessibilityIdentifier("native-signin-google")
    }

    private func inactive(_ reason: String, id: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text(.notActivated)).font(.caption.weight(.semibold))
            Text(reason).font(.caption).foregroundStyle(VEKAIDTheme.muted)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }

    private var divider: some View {
        HStack {
            Rectangle().fill(Color.white.opacity(0.18)).frame(height: 1)
            Image(systemName: "circle.fill").font(.system(size: 4)).foregroundStyle(VEKAIDTheme.muted)
            Rectangle().fill(Color.white.opacity(0.18)).frame(height: 1)
        }
        .accessibilityHidden(true)
    }
}


/// Avoid encouraging relay email collection or implying accounts merge across providers.
enum NativeProviderPrivacyCopy {
    static func text(_ locale: String) -> String { labels[locale] ?? labels["en"]! }
    static func hasCopy(_ locale: String) -> Bool { !(labels[locale] ?? "").isEmpty }
    private static let labels: [String: String] = [
        "fr": "Avec Apple ou Google, VEKAID ne demande ni votre nom ni votre adresse e-mail. Pour rouvrir votre compte local, utilisez la même méthode de connexion.",
        "en": "With Apple or Google, VEKAID does not ask for your name or email address. Use the same sign-in method to reopen your local account.",
        "ar": "عند استخدام Apple أو Google، لا يطلب VEKAID اسمك أو بريدك الإلكتروني. استخدم طريقة تسجيل الدخول نفسها لفتح حسابك المحلي مجددًا.",
        "de": "Bei Apple oder Google fragt VEKAID weder deinen Namen noch deine E-Mail-Adresse ab. Nutze dieselbe Anmeldemethode, um dein lokales Konto erneut zu öffnen.",
        "es": "Con Apple o Google, VEKAID no solicita tu nombre ni tu correo electrónico. Usa el mismo método de acceso para volver a abrir tu cuenta local.",
        "hi": "Apple या Google के साथ VEKAID आपका नाम या ईमेल नहीं माँगता। अपना स्थानीय खाता फिर खोलने के लिए वही साइन-इन तरीका इस्तेमाल करें।",
        "id": "Dengan Apple atau Google, VEKAID tidak meminta nama atau alamat email Anda. Gunakan metode masuk yang sama untuk membuka kembali akun lokal.",
        "it": "Con Apple o Google, VEKAID non chiede il tuo nome né il tuo indirizzo email. Usa lo stesso metodo di accesso per riaprire il tuo account locale.",
        "ja": "Apple または Google の利用時、VEKAID は氏名やメールアドレスを求めません。ローカルアカウントを再び開くには同じ方法でサインインしてください。",
        "ko": "Apple 또는 Google을 이용할 때 VEKAID는 이름이나 이메일 주소를 요청하지 않습니다. 로컬 계정을 다시 열려면 같은 로그인 방법을 사용하세요.",
        "nl": "Met Apple of Google vraagt VEKAID niet om je naam of e-mailadres. Gebruik dezelfde inlogmethode om je lokale account opnieuw te openen.",
        "pt": "Com Apple ou Google, o VEKAID não pede seu nome nem endereço de e-mail. Use o mesmo método de login para abrir novamente sua conta local.",
        "ru": "При входе через Apple или Google VEKAID не запрашивает имя или электронную почту. Для повторного открытия локального аккаунта используйте тот же способ входа.",
        "tr": "Apple veya Google ile VEKAID adınızı ya da e-posta adresinizi istemez. Yerel hesabınızı yeniden açmak için aynı giriş yöntemini kullanın.",
        "vi": "Với Apple hoặc Google, VEKAID không yêu cầu tên hay địa chỉ email của bạn. Dùng cùng phương thức đăng nhập để mở lại tài khoản cục bộ.",
        "zh-Hans": "使用 Apple 或 Google 时，VEKAID 不会要求提供姓名或电子邮件地址。请使用相同的登录方式重新打开本地账户。"
    ]
}



/// A distinct graphite/silver welcome surface; no bitmap scaling or reused tab background.
struct NativeWelcomeBackdrop: View {
    let animated: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !animated)) { timeline in
            let phase = animated ? sin(timeline.date.timeIntervalSinceReferenceDate / 9) : 0
            GeometryReader { geo in
                ZStack {
                    Color(red: 0.045, green: 0.048, blue: 0.06)
                    Ellipse()
                        .fill(LinearGradient(colors: [.clear, Color(red: 0.23, green: 0.26, blue: 0.30), .clear], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * 1.3, height: geo.size.height * 0.48)
                        .rotationEffect(.degrees(-36 + phase * 9))
                        .offset(x: geo.size.width * 0.25, y: -geo.size.height * 0.29)
                        .opacity(0.6)
                    LinearGradient(colors: [.black.opacity(0.05), .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                }
            }
        }.ignoresSafeArea().accessibilityHidden(true)
    }
}
