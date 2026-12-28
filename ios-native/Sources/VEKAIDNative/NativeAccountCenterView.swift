import StoreKit
import SwiftUI

/// Account & subscription: who is signed in, sign-out, account deletion (App Review 5.1.1(v)),
/// sync status, Premium, privacy and support. Every status line reflects real state.
struct NativeAccountCenterView: View {
    let language: NativeShellLocale

    @StateObject private var session = NativeAccountSession()
    @StateObject private var store = NativeSubscriptionStore()
    @State private var signInRequest: NativeSignInView.Mode?
    @State private var confirmDeletion = false
    @State private var deletionFailed = false
    @State private var exportURL: URL?
    @State private var exportFailed = false

    private func text(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                if let account = session.account {
                    accountSummary(account)
                    syncStatus
                    Button(text(.signOut)) { session.signOut() }
                        .disabled(session.phase == .working)
                        .accessibilityIdentifier("native-account-sign-out")
                    Text(text(.signOutDetail)).font(.footnote).foregroundStyle(.secondary)
                    Button(text(.deleteAccount), role: .destructive) { confirmDeletion = true }
                        .disabled(session.phase == .working)
                        .accessibilityIdentifier("native-account-delete")
                    if deletionFailed { Text(text(.deleteFailed)).font(.footnote).foregroundStyle(.secondary) }
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(text(.guestMode), systemImage: "person.crop.circle.badge.questionmark")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(VEKAIDTheme.ink)
                            .accessibilityIdentifier("native-account-guest")
                        Text(text(.guestDetail)).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    syncStatus
                    // Account creation stays reachable after onboarding (commercial P0).
                    Button {
                        signInRequest = .createAccount
                    } label: {
                        Text(text(.createAccount))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .vekaidSystemAction(emphasis: .primary)
                    .accessibilityIdentifier("native-account-create")
                    Button(text(.signInAction)) { signInRequest = .signIn }
                        .accessibilityIdentifier("native-account-sign-in")
                }
            }
            #if os(iOS)
            Section { NativeDeviceLockSetting(language: language) }
            #endif
            Section(text(.subscriptionTitle)) {
                NavigationLink {
                    NativePaywallView(language: language, store: store)
                } label: {
                    LabeledContent {
                        Text(store.isPremium ? text(.premiumActiveStatus) : text(.freePlanStatus))
                    } label: {
                        Label("VEKAID", systemImage: "checkmark.shield")
                    }
                }
                .accessibilityIdentifier("native-account-premium")
            }
            Section {
                NavigationLink { NativePrivacyView(language: language) } label: {
                    Label(text(.privacyTitle), systemImage: "hand.raised")
                }
                .accessibilityIdentifier("native-account-privacy")
                NavigationLink { NativeSupportView(language: language) } label: {
                    Label(text(.supportTitle), systemImage: "questionmark.bubble")
                }
                .accessibilityIdentifier("native-account-support")
            }
            Section(text(.dataTitle)) {
                if let exportURL {
                    ShareLink(item: exportURL) { Label(text(.exportTitle), systemImage: "square.and.arrow.up") }
                        .accessibilityIdentifier("native-account-export")
                } else if exportFailed {
                    Text(text(.exportFailed)).font(.footnote).foregroundStyle(.secondary)
                }
                Text(text(.exportDetail)).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(text(.accountTitle))
        .task {
            // Local and instant: the export link is ready as soon as the screen opens (on the
            // iOS 18 capture 42 it waited for the entitlement check).
            prepareExport()
            if await NativeAccountMaintenance.revalidate() { session.signOut() }
            await store.refreshEntitlements()
        }
        .onChange(of: session.account) { _ in prepareExport() }
        .sheet(item: $signInRequest) { mode in
            NativeSignInView(language: language, mode: mode) { _ in signInRequest = nil }
        }
        .confirmationDialog(text(.deleteConfirm), isPresented: $confirmDeletion, titleVisibility: .visible) {
            Button(text(.deleteAccount), role: .destructive) { Task { deletionFailed = !(await session.deleteActiveAccount()) } }
            Button(text(.cancel), role: .cancel) {}
        } message: {
            Text(text(.deleteDetail))
        }
    }

    /// Keep the real sync state next to the identity on the first screen, not below
    /// the potentially off-screen export section. This is still local-only storage.
    private var syncStatus: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text(.syncTitle)).font(.caption.weight(.semibold))
            Label(text(.syncOff), systemImage: "icloud.slash")
                .font(.subheadline)
        }
        .foregroundStyle(VEKAIDTheme.muted)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("native-account-sync")
    }

    /// The export file of the active space, prepared when the screen opens (small, local data).
    private func prepareExport() {
        do {
            exportURL = try NativeAccountExport.write(NativeAccountExport.archive())
            exportFailed = false
        } catch {
            exportURL = nil
            exportFailed = true
        }
    }

    private func accountSummary(_ account: NativeAccounts.Account) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(text(.accountActive), systemImage: "person.crop.circle.badge.checkmark")
                .font(.title2.weight(.semibold))
                .foregroundStyle(VEKAIDTheme.ink)
            Text(text(.signedInWith) + " " + account.links.map { NativeSignInView.providerName($0.provider, language) }
                .joined(separator: ", "))
                .font(.subheadline)
            Text(text(.createdLabel) + " " + account.createdAt.formatted(.dateTime.day().month().year().locale(language.locale)))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("native-account-summary")
    }
}

/// VEKAID Premium: free, monthly and yearly side by side, the price and period from StoreKit,
/// a visible restore, subscription management and the renewal terms (App Review 3.1.2).
struct NativePaywallView: View {
    let language: NativeShellLocale
    @ObservedObject var store: NativeSubscriptionStore

    @State private var selected = NativeSubscriptionCatalog.yearly
    @State private var managing = false
    @Namespace private var highlight
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.colorSchemeContrast) private var systemContrast

    // A plan may be temporarily unavailable from StoreKit. Never point purchase at an
    // invisible card: fall back to the first returned real offer, without inventing one.
    private var effectiveSelection: String? {
        store.product(selected)?.id ?? store.products.first?.id
    }

    private func text(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if store.mayOfferPurchases && store.state == .loaded {
                    Label(text(.testEnvironment), systemImage: "testtube.2")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Capsule().strokeBorder(Color.white.opacity(0.35)))
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native-paywall-test-environment")
                }
                freePlan
                plans
                actions
                if store.mayOfferPurchases || store.isPremium {
                    Text(text(.renewalTerms))
                        .font(.caption)
                        .foregroundStyle(VEKAIDTheme.muted)
                }
            }
            .padding(VEKAIDTheme.pageInset)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background { VEKAIDAtmosphere() }
        .navigationTitle(text(.subscriptionTitle))
        .navigationBarTitleDisplayMode(.inline)
        .task { if store.state == .idle { await store.load() } }
        .manageSubscriptionsSheet(isPresented: $managing)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VEKAIDMark()
                    .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 36 * 18 / 160, lineCap: .round, lineJoin: .round))
                    .frame(width: 36, height: 36)
                    .accessibilityHidden(true)
                Text(store.mayOfferPurchases || store.isPremium ? "VEKAID Premium" : "VEKAID")
                    .font(.largeTitle.bold())
                    .foregroundStyle(VEKAIDMark.silver)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native-paywall-title")
            }
            Text(text(.paywallSubtitle)).font(.title3).foregroundStyle(VEKAIDTheme.ink)
            if store.mayOfferPurchases {
                Text(text(.premiumScope)).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
            }
        }
    }

    private var freePlan: some View {
        VEKAIDPanel(.quiet) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(text(.freeTitle)).font(.headline)
                    Text(text(.freeDetail)).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                }
                Spacer(minLength: 8)
                if !store.isPremium {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(VEKAIDTheme.muted)
                        .accessibilityLabel(text(.freePlanStatus))
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("native-paywall-free")
    }

    @ViewBuilder private var plans: some View {
        switch store.state {
        case .idle, .loading:
            HStack(spacing: 10) { ProgressView(); Text(text(.loading)) }
                .foregroundStyle(VEKAIDTheme.muted)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native-paywall-loading")
        case .unavailable, .failed:
            unavailablePlans
        case .loaded:
            if store.mayOfferPurchases {
                VStack(spacing: 12) {
                    ForEach(store.products, id: \.id) { product in planCard(product) }
                }
            } else {
                unavailablePlans
            }
        }
    }

    private var unavailablePlans: some View {
        VEKAIDPanel(.quiet) {
            VStack(alignment: .leading, spacing: 10) {
                Label(store.mayOfferPurchases ? text(.offersUnavailable) : NativeReleaseQualityCopy.text(.freeLaunch, language.identifier),
                      systemImage: "checkmark.shield")
                    .font(.subheadline)
                    .accessibilityIdentifier("native-paywall-unavailable")
                if store.mayOfferPurchases {
                    Button(NativeReleaseQualityCopy.text(.retry, language.identifier)) { Task { await store.load() } }
                        .accessibilityIdentifier("native-paywall-retry")
                }
            }
        }
    }

    /// A stretchy highlight slides to the chosen plan (reference video: "stretchy highlight").
    private func planCard(_ product: Product) -> some View {
        let isSelected = effectiveSelection == product.id
        let yearly = product.id == NativeSubscriptionCatalog.yearly
        return Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.72)) { selected = product.id }
        } label: {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
            layout {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? VEKAIDTheme.accessibleAccent : VEKAIDTheme.muted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(yearly ? text(.yearly) : text(.monthly)).font(.headline)
                    // Its own line, never squeezed beside the title (it wrapped on iOS 26).
                    if yearly, let percent = store.yearlySavingsPercent {
                        // Savings remain factual and visible, not a second competing badge
                        // when the customer has selected the other plan.
                        Text(NativeCommerceCopy.savings(percent, language.identifier))
                            .font(.caption.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? VEKAIDTheme.ink : VEKAIDTheme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(product.displayName).font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                    Text(product.displayPrice).font(.title3.weight(.semibold).monospacedDigit())
                    Text(yearly ? text(.perYear) : text(.perMonth)).font(.caption).foregroundStyle(VEKAIDTheme.muted)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(isSelected ? VEKAIDTheme.surfaceRaised : VEKAIDTheme.surface)
                    if isSelected {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(appContrast || systemContrast == .increased ? VEKAIDTheme.paper : VEKAIDTheme.accentSecondary, lineWidth: 2)
                            .matchedGeometryEffect(id: "plan-highlight", in: highlight)
                    } else {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                    }
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(VEKAIDTheme.ink)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("native-paywall-plan-\(yearly ? "yearly" : "monthly")")
    }

    private var actions: some View {
        VStack(spacing: 14) {
            if store.isPremium {
                Label(text(.premiumActiveStatus), systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .accessibilityIdentifier("native-paywall-active")
                Button(text(.manage)) { managing = true }
                    .vekaidSystemAction(emphasis: .primary)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("native-paywall-manage")
            } else if store.mayOfferPurchases {
                Button {
                    guard let id = effectiveSelection, let product = store.product(id) else { return }
                    Task { await store.purchase(product) }
                } label: {
                    HStack(spacing: 8) {
                        if store.busy { ProgressView().tint(VEKAIDTheme.onPaper) }
                        Text(text(.subscribe))
                    }
                    .frame(maxWidth: .infinity)
                }
                .vekaidSystemAction(emphasis: .primary)
                .disabled(!store.mayOfferPurchases || store.state != .loaded || store.busy || effectiveSelection == nil)
                .accessibilityIdentifier("native-paywall-subscribe")
            }
            if store.mayOfferPurchases || store.isPremium {
                Button(text(.restore)) { Task { await store.restore() } }
                    .vekaidSystemAction(emphasis: .quiet)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .disabled(store.busy)
                    .accessibilityIdentifier("native-paywall-restore")
            }
            if let notice = store.notice {
                Text(message(notice))
                    .font(.footnote)
                    .foregroundStyle(VEKAIDTheme.ink)
                    .accessibilityIdentifier("native-paywall-notice")
            }
        }
        .foregroundStyle(VEKAIDTheme.ink)
    }

    private func message(_ notice: NativeSubscriptionStore.Notice) -> String {
        switch notice {
        case .purchased: return text(.purchased)
        case .restored: return text(.restored)
        case .nothingToRestore: return text(.nothingToRestore)
        case .pending: return text(.pending)
        case .failed: return text(.purchaseFailed)
        }
    }
}

struct NativePrivacyView: View {
    let language: NativeShellLocale

    private func text(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    /// Verified published page; Info.plist can supply an explicit HTTPS override.
    private var policy: URL? { NativeCommerceLinks.publishedURL("VEKAIDPrivacyPolicyURL") }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                if let policy {
                    Link(text(.privacyPolicy), destination: policy)
                        .accessibilityIdentifier("native-privacy-policy-link")
                } else {
                    Text(text(.privacyPolicyPending)).foregroundStyle(.secondary)
                        .accessibilityIdentifier("native-privacy-policy-pending")
                }
            }
            Section {
                Label(text(.privacyLocal), systemImage: "iphone")
                Label(text(.privacyTracking), systemImage: "eye.slash")
                Label(text(.privacyNetwork), systemImage: "network")
                Label(text(.privacyControl), systemImage: "square.and.arrow.up")
                Label(NativeReleaseQualityCopy.text(.localDiagnostic, language.identifier), systemImage: "waveform.path.ecg")
                NavigationLink { NativeProductMetricsView(language: language) } label: {
                    Label(NativeProductMetricsCopy.text(.title, language.identifier), systemImage: "chart.bar.xaxis")
                }
                .accessibilityIdentifier("native-privacy-product-metrics")
            }
        }
        .navigationTitle(text(.privacyTitle))
    }
}

struct NativeSupportView: View {
    let language: NativeShellLocale
    @ObservedObject private var diagnostics = NativeReleaseDiagnostics.shared

    private func text(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    /// Verified published page; Info.plist can supply an explicit HTTPS override.
    private var support: URL? { NativeCommerceLinks.publishedURL("VEKAIDSupportURL") }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(text(.supportBody))
                DisclosureGroup(NativeCodeRuleBook.text("Comment utiliser VEKAID ?", "How do I use VEKAID?", locale: language.identifier)) {
                    ForEach(NativeProductGuideDestination.allCases, id: \.rawValue) { destination in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(destination.title(language)).font(.headline)
                            Text(NativeProductGuideCopy.instruction(destination, language.identifier))
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Text(NativeCodeRuleBook.text("Tes missions restent sur cet appareil. Pour les transférer, exporte une sauvegarde et importe-la sur l’autre appareil ; l’identification seule n’active pas la synchronisation.", "Your missions remain on this device. To transfer them, export a backup and import it on the other device; sign-in alone does not enable synchronization.", locale: language.identifier)).font(.footnote)
                }
                .accessibilityIdentifier("native-support-product-help")
                if let support {
                    Link(text(.supportContact), destination: support)
                        .accessibilityIdentifier("native-support-link")
                } else {
                    Text(text(.supportPending)).foregroundStyle(.secondary)
                        .accessibilityIdentifier("native-support-pending")
                }
            }
            Section {
                NavigationLink { NativeFeedbackView(language: language) } label: {
                    Label(NativeLaunchCopy.text(.feedback, language.identifier), systemImage: "text.bubble")
                }
                .accessibilityIdentifier("native-support-feedback")
            }
            Section(NativeReleaseQualityCopy.text(.diagnostics, language.identifier)) {
                if let summary = diagnostics.summary {
                    LabeledContent(NativeReleaseQualityCopy.text(.crashesReceived, language.identifier),
                                   value: summary.crashReportCount.formatted(.number.locale(language.locale)))
                    Text(summary.receivedAt, style: .date)
                    if let report = summary.shareReport {
                        Text(NativeReleaseQualityCopy.text(.diagnosticShareDetail, language.identifier))
                            .font(.footnote).foregroundStyle(.secondary)
                        ShareLink(item: report) {
                            Label(NativeReleaseQualityCopy.text(.diagnosticShare, language.identifier),
                                  systemImage: "square.and.arrow.up")
                        }
                        .accessibilityIdentifier("native-support-diagnostic-share")
                    }
                } else {
                    Text(NativeReleaseQualityCopy.text(.noDiagnostic, language.identifier))
                }
                Text(NativeReleaseQualityCopy.text(.localDiagnostic, language.identifier))
                    .font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("native-support-diagnostics")
            }
            if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
               let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
                Section { LabeledContent(text(.versionLabel), value: "\(version) (\(build))") }
            }
        }
        .navigationTitle(text(.supportTitle))
    }
}

/// Public links are verified HTTPS routes, with explicit build configuration taking precedence.
enum NativeCommerceLinks {
    private static let published: [String: String] = [
        "VEKAIDPrivacyPolicyURL": "https://vekaid-t-engine.github.io/vekaid-app/vekaid-help/privacy/index.html",
        "VEKAIDSupportURL": "https://vekaid-t-engine.github.io/vekaid-app/vekaid-help/support/index.html"
    ]

    static func publishedURL(_ key: String, info: [String: Any] = Bundle.main.infoDictionary ?? [:]) -> URL? {
        // Fail closed on an explicit invalid override; never silently replace it.
        if info[key] != nil { return url(key, info: info) }
        return url(key, info: published)
    }

    static func url(_ key: String, info: [String: Any] = Bundle.main.infoDictionary ?? [:]) -> URL? {
        guard let raw = info[key] as? String, let url = URL(string: raw),
              url.scheme == "https", url.host?.isEmpty == false else { return nil }
        return url
    }
}

