import SwiftUI

/// Create an account or sign in with an email address (Firebase Authentication, see
/// NativeEmailAuth). Every state shown comes from Google's answer; when the account service is
/// not configured in this build the form says so and sends nothing.
struct NativeEmailAuthView: View {
    let language: NativeShellLocale
    @ObservedObject var session: NativeAccountSession
    @State var mode: NativeSignInView.Mode
    let attachGuestData: Bool
    let done: () -> Void

    @State private var email = ""
    @State private var password = ""
    @State private var resetSent = false
    @State private var revealPassword = false
    @FocusState private var field: Field?
    private enum Field: Hashable { case email, password }
    @Environment(\.scenePhase) private var scenePhase
    @State private var leftForVerification = false
    @State private var verificationLink = ""
    @State private var linkRejected = false

    init(language: NativeShellLocale, session: NativeAccountSession, mode: NativeSignInView.Mode,
         attachGuestData: Bool, done: @escaping () -> Void) {
        self.language = language
        self.session = session
        _mode = State(initialValue: mode)
        self.attachGuestData = attachGuestData
        self.done = done
    }

    private func text(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    private var configured: Bool { session.emailAuth != nil }
    private var working: Bool { session.phase == .working }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
            if session.pendingVerification == nil {
                HStack(spacing: 12) {
                    VEKAIDMark()
                        .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                        .frame(width: 42, height: 42).accessibilityHidden(true)
                    Text("VEKAID").font(.headline.weight(.semibold)).tracking(3)
                }.padding(.vertical, 5)
                Text(mode == .createAccount ? (language.identifier == "fr" ? "Crée ton espace." : "Create your space.") : (language.identifier == "fr" ? "Heureux de te retrouver." : "Welcome back."))
                    .font(.largeTitle.bold())
                Text(language.identifier == "fr" ? "Retrouve tes projets, tes apprentissages et ta veille dans ton espace personnel." : "Return to your projects, learning and news in your personal space.")
                    .foregroundStyle(.secondary)
            }
            if session.pendingVerification == nil {
                VStack(alignment: .leading, spacing: 16) {
                Picker("", selection: $mode) {
                    Text(text(.createAccount)).tag(NativeSignInView.Mode.createAccount)
                    Text(text(.signInAction)).tag(NativeSignInView.Mode.signIn)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("native-email-mode")
                if !configured {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(text(.notActivated)).font(.caption.weight(.semibold))
                        Text(text(.emailServiceInactive)).font(.caption).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native-email-inactive")
                }
                VStack(alignment: .leading, spacing: 7) {
                    Text(text(.emailLabel)).font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
                    TextField(text(.emailLabel), text: $email)
                        .textContentType(.username)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($field, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { field = .password }
                        .accessibilityIdentifier("native-email-address")
                }.padding(14).background(fieldBackground)
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(text(.passwordLabel)).font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
                        HStack {
                            Group {
                                if revealPassword {
                                    TextField(text(.passwordLabel), text: $password)
                                } else {
                                    SecureField(text(.passwordLabel), text: $password)
                                }
                            }
                            .textContentType(mode == .createAccount ? .newPassword : .password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($field, equals: .password)
                            .submitLabel(.go)
                            .onSubmit { if configured && !working && !email.isEmpty && !password.isEmpty { field = nil; Task { await submit() } } }
                            .accessibilityIdentifier("native-email-password")
                            Button {
                                revealPassword.toggle()
                            } label: {
                                Image(systemName: revealPassword ? "eye.slash" : "eye")
                                    .frame(width: 44, height: 44)
                            }.buttonStyle(.plain)
                             .accessibilityLabel(language.identifier == "fr" ? (revealPassword ? "Masquer le mot de passe" : "Afficher le mot de passe") : (revealPassword ? "Hide password" : "Show password"))
                        }
                    }.padding(.horizontal, 14).padding(.vertical, 8).background(fieldBackground)
                    if mode == .createAccount {
                        Text(text(.passwordRule)).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text(text(.signInPrivacy)).font(.footnote).foregroundStyle(.secondary)
                Button {
                    field = nil
                    Task { await submit() }
                } label: {
                    HStack(spacing: 8) {
                        if working { ProgressView() }
                        Text(mode == .createAccount ? text(.createAction) : text(.signInAction))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(VEKAIDActionStyle(emphasis: session.pendingVerification == nil ? .primary : .quiet))
                .disabled(!configured || working || email.isEmpty || password.isEmpty)
                .accessibilityIdentifier("native-email-submit")
                if mode == .signIn {
                    Button(text(.forgotPassword)) {
                        Task { resetSent = await session.sendPasswordReset(email) }
                    }
                    .disabled(!configured || working)
                    .buttonStyle(VEKAIDActionStyle(emphasis: .quiet))
                    .accessibilityIdentifier("native-email-forgot")
                }
            }
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    Text(text(.verifyCheck)).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    if let address = session.verificationAddress {
                        Label(address, systemImage: "envelope")
                            .font(.body.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("native-email-verification-address")
                    }
                    if session.emailFailure == nil { Text(text(.verifySent)) }
                    Button {
                        Task { await checkVerification() }
                    } label: {
                        HStack(spacing: 8) {
                            if working { ProgressView() }
                            Text(text(.verifyCheck))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(VEKAIDActionStyle(emphasis: .primary))
                    .disabled(working)
                    .accessibilityIdentifier("native-email-verified")
                    DisclosureGroup(language.identifier == "fr" ? "Le lien ne s’ouvre pas ?" : "Link not opening?") {
                        Text(language.identifier == "fr" ? "Vérifie aussi les indésirables. Copie le lien du dernier e-mail VEKAID et colle-le ici, sans le partager." : "Check spam too. Copy the link from the latest VEKAID email and paste it here. Do not share it.")
                            .font(.footnote).foregroundStyle(.secondary)
                        SecureField(language.identifier == "fr" ? "Lien de vérification" : "Verification link", text: $verificationLink)
                            .textContentType(.URL).autocorrectionDisabled()
                            .padding(12).background(fieldBackground)
                            .accessibilityIdentifier("native-email-verification-link")
                        Button(language.identifier == "fr" ? "Vérifier dans VEKAID" : "Verify in VEKAID") {
                            let pasted = verificationLink
                            verificationLink = ""
                            Task {
                                linkRejected = !(await session.confirmVerificationLink(pasted, attachGuestData: attachGuestData))
                                if !linkRejected { done() }
                            }
                        }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                            .disabled(working || verificationLink.isEmpty)
                        if linkRejected {
                            Text(language.identifier == "fr" ? "Vérification non confirmée. Demande un nouveau lien et réessaie." : "Verification not confirmed. Request a new link and try again.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let remaining = max(0, Int(ceil(session.verificationResendAfter?.timeIntervalSince(context.date) ?? 0)))
                        Button {
                            resetSent = false
                            Task { await session.resendVerification() }
                        } label: {
                            HStack {
                                Text(text(.resendVerification))
                                if remaining > 0 { Text(String(format: "%d:%02d", remaining / 60, remaining % 60)).monospacedDigit() }
                            }
                        }
                        .disabled(working || remaining > 0)
                        .buttonStyle(VEKAIDActionStyle(emphasis: .quiet))
                        .accessibilityIdentifier("native-email-resend")
                    }
                    Button(text(.cancel)) {
                        session.discardPendingVerification()
                        password = ""
                        leftForVerification = false
                        verificationLink = ""
                        linkRejected = false
                    }
                    .disabled(working)
                    .buttonStyle(VEKAIDActionStyle(emphasis: .quiet))
                    .accessibilityIdentifier("native-email-cancel-verification")
                }
            }
            if let message {
                Text(message)
                    .font(.footnote)
                    .accessibilityIdentifier("native-email-message")
            }
        }
            .padding(24).frame(maxWidth: 520).frame(maxWidth: .infinity)
            }
        .background { NativeWelcomeBackdrop(animated: false) }
        .preferredColorScheme(.dark)
        .navigationTitle(mode == .createAccount ? text(.createAccount) : text(.signInAction))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: scenePhase) { next in
            if next == .background && session.pendingVerification != nil {
                leftForVerification = true
            } else if next == .active && leftForVerification {
                leftForVerification = false
                if session.pendingVerification != nil && !working {
                    Task { await checkVerification() }
                }
            }
        }
        .onChange(of: session.pendingVerification) { pending in
            if pending != nil { password = ""; revealPassword = false }
        }
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white.opacity(0.055))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.white.opacity(0.20), lineWidth: 1) }
    }

    private func checkVerification() async {
        if await session.confirmVerification(attachGuestData: attachGuestData) { done() }
    }

    private var message: String? {
        if resetSent { return text(.resetSent) }
        switch session.emailFailure {
        case nil, .some(.notConfigured): return nil
        case .some(.invalidEmail): return text(.invalidEmail)
        case .some(.weakPassword): return text(.errorWeakPassword)
        case .some(.emailExists): return text(.errorEmailExists)
        case .some(.invalidCredentials), .some(.userDisabled): return text(.errorCredentials)
        case .some(.tooManyAttempts): return text(.errorTooMany)
        case .some(.notVerified): return text(.notVerified)
        case .some(.network), .some(.invalidResponse): return text(.errorNetwork)
        }
    }

    private func submit() async {
        resetSent = false
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch mode {
        case .createAccount:
            await session.signUpWithEmail(address, password: password)
        case .signIn:
            if await session.signInWithEmail(address, password: password, attachGuestData: attachGuestData) { done() }
        }
    }
}

