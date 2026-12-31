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
    @State private var resetSentAddress: String?
    @State private var resetResendAfter: Date?
    @State private var revealPassword = false
    @FocusState private var field: Field?
    private enum Field: Hashable { case email, password }
    @Environment(\.scenePhase) private var scenePhase
    @State private var leftForVerification = false
    @State private var verificationLink = ""
    @State private var linkRejected = false
    @Environment(\.vekaidLargerTouchTargets) private var largerTouchTargets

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

    private func auth(_ key: NativeAuthCopy.Key) -> String {
        NativeAuthCopy.text(key, language.identifier)
    }

    private var touchTarget: CGFloat {
        NativeTouchTargets.minimum(44, enlarged: largerTouchTargets)
    }

    private var configured: Bool { session.emailAuth != nil }
    private var working: Bool { session.phase == .working }
    private var normalizedAddress: String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }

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
                Text(mode == .createAccount ? auth(.createSpaceTitle) : auth(.welcomeBackTitle))
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(mode == .createAccount ? auth(.createSpaceSubtitle) : auth(.welcomeBackSubtitle))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if session.pendingVerification == nil {
                VStack(alignment: .leading, spacing: 16) {
                Picker("", selection: $mode) {
                    Text(text(.createAccount)).tag(NativeSignInView.Mode.createAccount)
                    Text(text(.signInAction)).tag(NativeSignInView.Mode.signIn)
                }
                .pickerStyle(.segmented)
                .disabled(working)
                .accessibilityLabel(Text(auth(.accountTypeLabel)))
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
                        .disabled(working)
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
                            .disabled(working)
                            .accessibilityIdentifier("native-email-password")
                            Button {
                                revealPassword.toggle()
                            } label: {
                                Image(systemName: revealPassword ? "eye.slash" : "eye")
                                    .frame(width: touchTarget, height: touchTarget)
                            }.buttonStyle(.plain)
                             .disabled(working)
                             .accessibilityLabel(Text(auth(revealPassword ? .hidePassword : .showPassword)))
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
                if mode == .signIn { resetControl }
            }
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    Text(auth(.verifyTitle))
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if let address = session.verificationAddress {
                        Label(address, systemImage: "envelope").privacySensitive()
                            .font(.body.weight(.medium))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("native-email-verification-address")
                    }
                    if session.emailFailure == nil {
                        Text(text(.verifySent)).fixedSize(horizontal: false, vertical: true)
                    }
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
                    DisclosureGroup(auth(.linkNotOpeningTitle)) {
                        Text(auth(.linkNotOpeningBody))
                            .font(.footnote).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        SecureField(auth(.verificationLinkLabel), text: $verificationLink)
                            .textContentType(.URL).autocorrectionDisabled().textInputAutocapitalization(.never)
                            .privacySensitive()
                            .padding(12).background(fieldBackground)
                            .disabled(working)
                            .accessibilityIdentifier("native-email-verification-link")
                        Button(auth(.verifyInAppAction)) {
                            let pasted = verificationLink
                            verificationLink = ""
                            Task {
                                let confirmed = await session.confirmVerificationLink(pasted, attachGuestData: attachGuestData)
                                linkRejected = !confirmed && session.emailFailure == .notVerified
                                if confirmed { done() }
                            }
                        }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                            .disabled(working || verificationLink.isEmpty)
                        if linkRejected {
                            Text(auth(.linkNotConfirmed))
                                .font(.footnote).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let remaining = max(0, Int(ceil(session.verificationResendAfter?.timeIntervalSince(context.date) ?? 0)))
                        Button {
                            resetSentAddress = nil
                            linkRejected = false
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
                    if session.emailFailure == .invalidCredentials || session.emailFailure == .userNotFound {
                        Button(text(.signInAction)) {
                            let address = session.verificationAddress ?? email
                            session.discardPendingVerification()
                            email = address
                            password = ""
                            verificationLink = ""
                            leftForVerification = false
                            linkRejected = false
                            mode = .signIn
                            field = .password
                        }
                        .disabled(working)
                        .buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                        .accessibilityIdentifier("native-email-recover-session")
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
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native-email-message")
            }
        }
            .padding(24).frame(maxWidth: 520).frame(maxWidth: .infinity)
            }
        .background { NativeWelcomeBackdrop(animated: false) }
        .preferredColorScheme(.dark)
        .navigationTitle(mode == .createAccount ? text(.createAccount) : text(.signInAction))
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            password = ""
            verificationLink = ""
            revealPassword = false
        }
        .onChange(of: scenePhase) { next in
            if next != .active { revealPassword = false }
            if next == .background && session.pendingVerification != nil {
                verificationLink = ""
                leftForVerification = true
            } else if next == .active && leftForVerification {
                leftForVerification = false
                if session.pendingVerification != nil && !working {
                    Task { await checkVerification() }
                }
            }
        }
        .onChange(of: email) { _ in resetSentAddress = nil }
        .onChange(of: mode) { _ in
            resetSentAddress = nil
            password = ""
            revealPassword = false
        }
        .onChange(of: verificationLink) { _ in if !verificationLink.isEmpty { linkRejected = false } }
        .onChange(of: session.pendingVerification) { pending in
            if pending != nil { password = ""; revealPassword = false }
        }
    }

    @ViewBuilder private var resetControl: some View {
        if let until = resetResendAfter {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = max(0, Int(ceil(until.timeIntervalSince(context.date))))
                resetButton(remaining: remaining)
                    .onChange(of: remaining) { value in
                        if value == 0 { resetResendAfter = nil }
                    }
            }
        } else {
            resetButton(remaining: 0)
        }
    }

    private func resetButton(remaining: Int) -> some View {
        Button {
            let address = normalizedAddress
            guard configured, !working, !address.isEmpty,
                  resetResendAfter.map({ Date() >= $0 }) ?? true else { return }
            field = nil
            resetSentAddress = nil
            Task {
                // Session serializes reset with sign-in and verification; never disclose account existence.
                if await session.sendPasswordReset(address) {
                    resetResendAfter = Date().addingTimeInterval(60)
                    if normalizedAddress == address && mode == .signIn { resetSentAddress = address }
                }
            }
        } label: {
            HStack {
                Text(text(.forgotPassword))
                if remaining > 0 { Text(String(format: "%d:%02d", remaining / 60, remaining % 60)).monospacedDigit() }
            }
        }
        .disabled(!configured || working || normalizedAddress.isEmpty || remaining > 0)
        .buttonStyle(VEKAIDActionStyle(emphasis: .quiet))
        .accessibilityIdentifier("native-email-forgot")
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
        if mode == .signIn, resetSentAddress == normalizedAddress { return text(.resetSent) }
        switch session.emailFailure {
        case nil, .some(.notConfigured): return nil
        case .some(.invalidEmail): return text(.invalidEmail)
        case .some(.weakPassword): return text(.errorWeakPassword)
        case .some(.emailExists): return text(.errorEmailExists)
        case .some(.invalidCredentials), .some(.userDisabled), .some(.userNotFound): return text(.errorCredentials)
        case .some(.tooManyAttempts): return text(.errorTooMany)
        case .some(.notVerified): return text(.notVerified)
        case .some(.network), .some(.invalidResponse): return text(.errorNetwork)
        }
    }

    private func submit() async {
        resetSentAddress = nil
        let address = normalizedAddress
        switch mode {
        case .createAccount:
            await session.signUpWithEmail(address, password: password)
        case .signIn:
            if await session.signInWithEmail(address, password: password, attachGuestData: attachGuestData) { done() }
        }
    }
}

