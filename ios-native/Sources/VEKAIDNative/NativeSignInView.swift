import AuthenticationServices
import SwiftUI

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

    private var googleButton: some View {
        let enabled = session.isAvailable(.google) && session.phase != .working
        let primary = primaryProvider == .google
        return Button {
            Task { if await session.signInWithGoogle(attachGuestData: attachGuestData) { done(true) } }
        } label: {
            HStack(spacing: 10) {
                if session.phase == .working {
                    ProgressView().tint(primary && (appContrast || systemContrast == .increased) ? VEKAIDTheme.onPaper : VEKAIDTheme.ink)
                }
                Text(text(.googleContinue)).font(primary ? .body.weight(.semibold) : .subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: primary ? 56 : 48)
            .foregroundStyle(primary && (appContrast || systemContrast == .increased) ? VEKAIDTheme.onPaper : VEKAIDTheme.ink)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(primary ? (appContrast || systemContrast == .increased ? VEKAIDTheme.paper : VEKAIDTheme.primaryAction) : VEKAIDTheme.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(primary ? (appContrast || systemContrast == .increased ? VEKAIDTheme.onPaper : VEKAIDTheme.accessibleAccent).opacity(0.65) : Color.white.opacity(0.22)))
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
