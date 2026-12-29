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
    @Environment(\.scenePhase) private var scenePhase
    @State private var leftForVerification = false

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
        VEKAIDSignatureForm(calm: true) {
            if session.pendingVerification == nil {
                VEKAIDSection(mode == .createAccount ? text(.createAccount) : text(.signInAction)) {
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
                NativeLabeledField(label: text(.emailLabel), text: $email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("native-email-address")
                VStack(alignment: .leading, spacing: 4) {
                    Text(text(.passwordLabel)).font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
                    SecureField(text(.passwordLabel), text: $password)
                        .textContentType(mode == .createAccount ? .newPassword : .password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("native-email-password")
                    if mode == .createAccount {
                        Text(text(.passwordRule)).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text(text(.signInPrivacy)).font(.footnote).foregroundStyle(.secondary)
                Button {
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
                VEKAIDSection(text(.verifyCheck)) {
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
            if pending != nil { password = "" }
        }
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
