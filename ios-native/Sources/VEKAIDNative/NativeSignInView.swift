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
    /// True when an account was opened; false when the user went on as a guest or closed.
    let done: (Bool) -> Void

    @StateObject private var session = NativeAccountSession()
    @State private var attachGuestData = true
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var appeared = false

    private func text(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    providers
                    Toggle(text(.attachData), isOn: $attachGuestData)
                        .font(.subheadline)
                        .tint(VEKAIDTheme.accent)
                        .accessibilityIdentifier("native-signin-attach")
                    divider
                    Button(text(.guestContinue)) { done(false) }
                        .buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("native-signin-guest")
                    if session.phase == .failed {
                        Label(text(.signInFailed), systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(VEKAIDTheme.ink)
                            .accessibilityIdentifier("native-signin-failed")
                    }
                    Text(text(.signInPrivacy))
                        .font(.footnote)
                        .foregroundStyle(VEKAIDTheme.muted)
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
            .background { VEKAIDTheme.floating.ignoresSafeArea() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(text(.cancel)) { done(false) }
                        .accessibilityIdentifier("native-signin-close")
                }
            }
        }
        .onAppear {
            withAnimation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.9)) {
                appeared = true
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            VEKAIDMark()
                .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 44 * 18 / 160, lineCap: .round, lineJoin: .round))
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            Text(mode == .createAccount ? text(.createAccount) : text(.signInTitle))
                .font(.largeTitle.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("native-signin-title")
            Text(text(.signInSubtitle))
                .font(.body)
                .foregroundStyle(VEKAIDTheme.muted)
        }
    }

    private var providers: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Available routes first; inactive providers stay visible with their real reason.
            if session.isAvailable(.apple) { appleButton }
            if session.isAvailable(.google) { googleButton }
            if session.isAvailable(.github) { githubButton }
            emailButton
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
    }

    /// GitHub's Device Flow (GitHubAuthView); the identity GitHub's API confirms becomes the
    /// account's link. Optional: VEKAID never depends on GitHub to work.
    @ViewBuilder private var githubButton: some View {
        if session.isAvailable(.github) {
            NavigationLink {
                GitHubAuthView(language: language) { identity in
                    if session.completeGitHub(identity, attachGuestData: attachGuestData) { done(true) }
                }
            } label: { providerLabel(text(.githubContinue), icon: "chevron.left.forwardslash.chevron.right") }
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
        } label: { providerLabel(text(.emailContinue), icon: "envelope") }
        .accessibilityIdentifier("native-signin-email")
    }

    private func providerLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).accessibilityHidden(true)
            Text(title).font(.body.weight(.semibold))
        }
        .frame(maxWidth: .infinity, minHeight: 52)
        .foregroundStyle(VEKAIDTheme.ink)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(VEKAIDTheme.Elevation.primary.color))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.14)))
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
        return SignInWithAppleButton(.continue) { request in
            request.requestedScopes = []   // only the stable user identifier
        } onCompletion: { result in
            if session.completeApple(result, attachGuestData: attachGuestData) { done(true) }
        }
        .signInWithAppleButtonStyle(.white)
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.42)
        .accessibilityIdentifier("native-signin-apple")
    }

    private var googleButton: some View {
        let enabled = session.isAvailable(.google) && session.phase != .working
        return Button {
            Task { if await session.signInWithGoogle(attachGuestData: attachGuestData) { done(true) } }
        } label: {
            HStack(spacing: 10) {
                if session.phase == .working { ProgressView().tint(VEKAIDTheme.onPaper) }
                Text(text(.googleContinue)).font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(VEKAIDTheme.onPaper)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(VEKAIDTheme.paper))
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
