import SwiftUI
import Foundation
#if os(iOS)
import UIKit
#endif

public struct RootView: View {
    private enum SectionID: String {
        case home, work, academy, intelligence, you
    }
    /// Missions of the active space (NativeAccounts): today's key for the guest.
    @AppStorage private var stored: Data
    @State private var missionBaseline: Data?
    @State private var missionOwner = NativeAccountLoadToken()
    private let missionStorageKey: String
    @AppStorage("vekaid.native.reduceMotion.v1") private var appReduceMotion = false
    @AppStorage("vekaid.native.increasedContrast.v1") private var appIncreasedContrast = false
    @AppStorage(NativeReadingMode.preferenceKey) private var simplifiedReading = false
    @AppStorage(NativeTouchTargets.preferenceKey) private var largerTouchTargets = false
    @AppStorage(NativeTextScale.preferenceKey) private var textScale: NativeTextScale = .system
    @Environment(\.dynamicTypeSize) private var systemTextSize
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.defaultMinListRowHeight) private var inheritedListRowHeight
    @State private var opticalEngine = LivingOpticsSpring()
    @State private var missions: [Mission] = []
    @Namespace private var homeMotion
    @Namespace private var workMotion
    @Namespace private var profileMotion
    @State private var missionStatusSaveFailed = false
    @State private var lastMissionChange: Mission?
    @State private var workRootRevision = 0
    @State private var profileRootRevision = 0
    @State private var homeMissionComposer = false
    @State private var homeMissionDraftID = UUID()
    @State private var title = ""
    @State private var structuredDraftID = UUID()
    @State private var followupDraftID = UUID()
    @State private var missionFilter: NativeMissionFilter = .all
    @State private var missionSearch = ""
    @FocusState private var workTitleFocused: Bool
    @State private var failed = false
    @State private var loaded = false
    @State private var selection: SectionID = .home
    @Environment(\.locale) private var systemLocale
    @AppStorage(NativeShellLocale.preferenceKey) private var preferredLanguage = ""
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.scenePhase) private var scenePhase
    // Account changes rebuild the root. Only the first active root in this process owns the intro.
    @MainActor private static var didPresentIntro = false
    @State private var showIdent = false
    @State private var commandSearch = false
    @State private var productGuide = false
    @State private var pendingGuideDestination: NativeProductGuideDestination?
    @State private var pendingCommand: NativeCommand?
    @State private var importedGitHubSnapshot: NativeGitHubSnapshot?
    @State private var homeCommands: [NativeCommand] = []
    @State private var academyRoutes: [AcademyRoute] = []
    @State private var intelligenceRoutes: [NativeIntelligenceRoute] = []
    @AppStorage(NativeAccounts.storageKey(NativeOnboarding.completedKey)) private var onboardingCompleted = false
    @AppStorage("vekaid.native.entryChoice.v2") private var entryChoiceMade = false
    @State private var entryMode: NativeSignInView.Mode = .signIn
    @AppStorage(NativeHomeWalkthrough.preferenceKey) private var homeWalkthrough: NativeHomeWalkthrough = .inactive
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false
    // React immediately even if a defaults domain overrides the saved value during this launch.
    @State private var enteredAppDuringThisLaunch = false
    /// Each request to open the Academy on security counts: the view is recreated for every one,
    /// so a request made after the user cleared the filter applies again.
    // Only the validated public URL survives a change of account/root identity.
    @SceneStorage("vekaid.widget.pendingPractice.v1") private var pendingPractice = ""
    @State private var dailyPractice: DailyPracticeRoute?
    private var readyWidgetDestination: String {
        guard scenePhase == .active, !showIdent, !commandSearch, !productGuide,
              !homeMissionComposer else { return "" }
        return pendingPractice
    }
    @State private var academySecurityRequests = 0

    /// The app recreates RootView when this device key changes, so every personal value is
    /// read again from the new space.
    public static let activeSpaceKey = NativeAccounts.activeSpaceKey

    @AppStorage private var learner: String
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.goalKey)) private var personalGoal = ""
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.interestKey)) private var personalInterest = ""
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.levelKey)) private var personalLevel = ""
    private var profile: NativeLearnerProfile? { NativeLearnerProfile.stored(learner) }

    public init() {
        _learner = AppStorage(wrappedValue: "", NativeAccounts.storageKey(NativeLearnerProfile.storageKey))
        let key = NativeAccounts.storageKey("vekaid.native.missions.v1")
        missionStorageKey = key
        _stored = AppStorage(wrappedValue: Data(), key)
        #if canImport(UIKit)
        VEKAIDNavigationAppearance.install()
        #endif
    }

    private var language: NativeShellLocale {
        .resolve(preferredLanguage, systemIdentifier: systemLocale.identifier)
    }

    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }

    public var body: some View {
        Group {
            entryContent
                .allowsHitTesting(!showIdent || reduceMotion)
        }
        // The language chosen in VEKAID, not only the iPhone's: Veille read the system locale, so
        // articles stayed in French under another interface language (build 26 physical review).
        .onOpenURL { url in
            if url.absoluteString == "vekaid-academy://session" || url.absoluteString == "vekaid-briefing://daily" {
                showIdent = false
                dailyPractice = nil
                pendingPractice = url.absoluteString
            } else if let route = DailyPracticeRoute(url: url) {
                showIdent = false
                if dailyPractice?.id != route.id { pendingPractice = url.absoluteString }
            }
        }
        .environment(\.locale, language.locale)
        .environment(\.threadMissionAccess, loaded && !failed
            ? ThreadMissionAccess(missions: missions, update: updateMissionFromSource, create: createThreadMission) : nil)
        #if os(iOS)
        .background { NativeDeviceLock(language: language) }
        #endif
        // A mission or Studio project really saved: one short success tap (refinement lot 4).
        .vekaidSuccessFeedback(trigger: missions.count) { old, new in new > old }
        .sheet(isPresented: $commandSearch, onDismiss: runPendingCommand) {
            NativeCommandPalette(language: language) { destination in
                pendingCommand = destination
                commandSearch = false
            }
        }
        .sheet(isPresented: $productGuide, onDismiss: {
            guard let destination = pendingGuideDestination else { return }
            pendingGuideDestination = nil
            openProductGuide(destination)
        }) {
            NativeProductGuide(language: language) { destination in
                pendingGuideDestination = destination
                productGuide = false
            }
        }
        .nativeShellLocale(language)
        .dynamicTypeSize(textScale.resolved(system: systemTextSize, larger: .xLarge, largest: .xxxLarge))
        .tint(VEKAIDTheme.tint)   // silver / neutral titanium for controls
        .preferredColorScheme(.dark)
        .overlay {
            if showIdent && !reduceMotion && scenePhase == .active {
                LaunchIdent().transition(.opacity).allowsHitTesting(false)
            }
        }
        .environment(\.vekaidReduceMotion, appReduceMotion)
        .environment(\.vekaidIncreasedContrast, appIncreasedContrast)
        .environment(\.vekaidLargerTouchTargets, largerTouchTargets)
        .environment(\.defaultMinListRowHeight, NativeTouchTargets.minimum(inheritedListRowHeight, enlarged: largerTouchTargets))
        .onChange(of: scenePhase) { phase in
            if phase != .active { opticalEngine.endPreview() }
            if phase != .active { showIdent = false }
            else if loaded { refreshMissionSnapshot() }
        }
        .task(id: scenePhase) { @MainActor in
            guard scenePhase == .active, !Task.isCancelled, !Self.didPresentIntro else { return }
            Self.didPresentIntro = true
            showIdent = !reduceMotion && pendingPractice.isEmpty
        }
        .task(id: scenePhase) {
            if scenePhase == .active { await NativeReminderScheduler.opened(locale: language.identifier) }
        }
        .onChange(of: reduceMotion) { reduced in
            if reduced { showIdent = false }
        }
        .onChange(of: stored) { _ in
            if loaded { refreshMissionSnapshot() }
        }
        .task(id: showIdent && !reduceMotion) {
            guard showIdent else { return }
            if !reduceMotion { try? await Task.sleep(nanoseconds: NativeLaunchMotion.durationMS * 1_000_000) } // Ident duration only; no data load waits on it.
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { showIdent = false }
        }
        .task {
            guard !loaded else { return }
            refreshMissionSnapshot()
            loaded = true
        }
    }

    @ViewBuilder private var entryContent: some View {
        if !entryChoiceMade && NativeAccountRegistry.active() == nil {
            NativeSignInView(language: language, mode: entryMode, startup: true,
                             changeMode: { entryMode = $0 }) { _ in
                entryChoiceMade = true
            }
        } else if onboardingCompleted || enteredAppDuringThisLaunch {
            mainTabs
                .task(id: readyWidgetDestination) {
                    guard !Task.isCancelled, !readyWidgetDestination.isEmpty else { return }
                    // Widget destinations are consumed only after account choice and onboarding.
                    switch pendingPractice {
                    case "vekaid-academy://session":
                        // Keep a running lesson and its unsaved screen state intact.
                        selection = .academy
                        pendingPractice = ""
                    case "vekaid-briefing://daily":
                        selection = .home
                        homeCommands = [.briefing]
                        pendingPractice = ""
                    default:
                        guard let url = URL(string: pendingPractice), let target = DailyPracticeRoute(url: url) else {
                            pendingPractice = ""
                            return
                        }
                        dailyPractice = target
                    }
                }
                .sheet(item: $dailyPractice) { route in
                    NavigationStack {
                        AcademyView(targetLessonID: route.id)
                            .onAppear {
                                if let url = URL(string: pendingPractice), DailyPracticeRoute(url: url)?.id == route.id {
                                    pendingPractice = ""
                                }
                            }
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button(NativeReleaseCopy.text(.close, language: language)) {
                                        dailyPractice = nil
                                    }
                                }
                            }
                    }
                }
        } else {
            NativePersonalSetup(language: language) { finishOnboarding(nil) }
        }
    }

    private var mainTabs: some View {
        VStack(spacing: 0) {
        TabView(selection: $selection) {
            NavigationStack(path: $homeCommands) {
                home
                    .navigationDestination(for: NativeCommand.self, destination: commandDestination)
            }.vekaidDockHost(opticalEngine: opticalEngine).tabItem { Label(language.text(.home), systemImage: "house").accessibilityIdentifier("vekaid.dock.home") }.tag(SectionID.home)
                .environment(\.vekaidOpticsSection, .fan)
                .environment(\.vekaidOpticsActive, selection == .home)
            NavigationStack {
                work.toolbar { commandToolbar }
            }
                .id(workRootRevision)
                .vekaidDockHost(opticalEngine: opticalEngine)
                .tabItem { Label(language.text(.work), systemImage: "briefcase").accessibilityIdentifier("vekaid.dock.work") }.tag(SectionID.work)
                .environment(\.vekaidOpticsSection, .stack)
                .environment(\.vekaidOpticsActive, selection == .work)
            NavigationStack(path: $academyRoutes) {
                AcademyView(preselectingCybersecurity: academySecurityRequests > 0)
                    // The preselection is read when the view is created: every request recreates it.
                    .id(academySecurityRequests).toolbar { commandToolbar }
            }
                .vekaidDockHost(opticalEngine: opticalEngine)
                .tabItem { Label(language.text(.academy), systemImage: "graduationcap").accessibilityIdentifier("vekaid.dock.academy") }.tag(SectionID.academy)
                .environment(\.vekaidOpticsSection, .ascent)
                .environment(\.vekaidOpticsActive, selection == .academy)
            NavigationStack(path: $intelligenceRoutes) {
                NativeIntelligenceHub(language: language, snapshot: $importedGitHubSnapshot) {
                    academyRoutes.removeAll()
                    academySecurityRequests += 1
                    selection = .academy
                }
                    .toolbar { commandToolbar }
            }
                .vekaidDockHost(opticalEngine: opticalEngine)
                .tabItem { Label(language.text(.intel), systemImage: "antenna.radiowaves.left.and.right").accessibilityIdentifier("vekaid.dock.intelligence") }.tag(SectionID.intelligence)
                .environment(\.vekaidOpticsSection, .leaf)
                .environment(\.vekaidOpticsActive, selection == .intelligence)
            NavigationStack {
                settings.toolbar { commandToolbar }
            }
                .id(profileRootRevision)
                .vekaidDockHost(opticalEngine: opticalEngine)
                .tabItem { Label(language.text(.you), systemImage: "person.crop.circle").accessibilityIdentifier("vekaid.dock.you") }.tag(SectionID.you)
                .environment(\.vekaidOpticsSection, .orbit)
                .environment(\.vekaidOpticsActive, selection == .you)
        }
            .frame(maxHeight: .infinity)
            // Physically separate the two siblings: no bottom inset or overlay on navigation content.
            // iOS 26+: system TabView draws the floating interactive Liquid Glass tab bar.
            // Retain the proven custom dock only on older systems.
            if !VEKAIDSystemGlass.available {
                VEKAIDDock(items: dockItems, selection: $selection, onReselect: popToRoot,
                           onOpticalPreview: { opticalEngine.preview(position: $0) },
                           onOpticalEnd: { opticalEngine.endPreview() })
            }

        }
        .background { VEKAIDAtmosphere() }
        .environment(\.vekaidOpticsEngine, opticalEngine)
        .onChange(of: selection) { destination in
            opticalEngine.select(opticalForm(destination), moving: !reduceMotion)
            if destination == .work { homeWalkthrough = homeWalkthrough.visitingWork() }
            if destination == .academy { homeWalkthrough = homeWalkthrough.visitingAcademy() }
        }
        .onChange(of: reduceMotion) { reduced in
            opticalEngine.select(opticalForm(selection), moving: !reduced)
        }
        .onAppear { opticalEngine.select(opticalForm(selection), moving: false) }
    }

    private func opticalForm(_ tab: SectionID) -> VEKAIDPrismForm {
        switch tab {
        case .home: return .fan
        case .work: return .stack
        case .academy: return .ascent
        case .intelligence: return .leaf
        case .you: return .orbit
        }
    }

    // Same titles as the former system tab items, original VEKAID dock icons; identifiers for UI tests.
    private var dockItems: [VEKAIDDockItem<SectionID>] {
        [VEKAIDDockItem(id: .home, title: language.text(.home), glyph: .today, identifier: "vekaid.dock.home"),
         VEKAIDDockItem(id: .work, title: language.text(.work), glyph: .work, identifier: "vekaid.dock.work"),
         VEKAIDDockItem(id: .academy, title: language.text(.academy), glyph: .learn, identifier: "vekaid.dock.academy"),
         VEKAIDDockItem(id: .intelligence, title: language.text(.intel), glyph: .intel,
                        identifier: "vekaid.dock.intelligence"),
         VEKAIDDockItem(id: .you, title: language.text(.you), glyph: .you, identifier: "vekaid.dock.you")]
    }

    /// The system tab bar popped a tab to its root when re-selected; the dock keeps that.
    private func popToRoot(_ tab: SectionID) {
        switch tab {
        case .home: homeCommands.removeAll()
        case .academy: academyRoutes.removeAll()
        case .intelligence: intelligenceRoutes.removeAll()
        case .work: workRootRevision += 1
        case .you: profileRootRevision += 1
        }
    }


    private func finishOnboarding(_ goal: NativeOnboarding.Goal?) {
        // Respect an explicitly chosen destination; only the direct Home entry offers the tour.
        if goal == nil { homeWalkthrough = .missions }
        switch NativeOnboarding.finish(goal) {
        case .home: selection = .home
        case .academy: selection = .academy
        case .academySecurity:
            academySecurityRequests += 1
            selection = .academy
        case .work: selection = .work
        case .live:
            selection = .intelligence
            intelligenceRoutes = [.live]
        case .agents:
            selection = .home
            if NativeInternalSpace.isOn(internalSpace) { homeCommands = [.agents] }
        case .briefing:
            selection = .home
            homeCommands = [.briefing]
        }
        onboardingCompleted = true
        enteredAppDuringThisLaunch = true
    }

    private var commandToolbar: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                pendingCommand = nil
                commandSearch = true
            } label: {
                Image(systemName: "magnifyingglass").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel(Text(NativeCommandCopy(language).title))
            .accessibilityIdentifier("native-command-open")
            .keyboardShortcut("k", modifiers: .command)
        }
    }

    private func launchProfile(_ profile: NativeLearnerProfile) {
        switch profile {
        case .beginner: openProductGuide(.academy)
        case .student: openSuggestion(.certifications)
        case .technician: openProductGuide(.live)
        case .developer: openProductGuide(.code)
        case .itPro: openProductGuide(.work)
        case .cyberSwitch: openSuggestion(.academySecurity)
        }
    }

    private func openSuggestion(_ suggestion: NativeLearnerProfile.Suggestion) {
        if suggestion == .academySecurity { academySecurityRequests += 1 }
        pendingCommand = suggestion.command
        runPendingCommand()
    }

    private func runPendingCommand() {
        guard let command = pendingCommand else { return }
        pendingCommand = nil
        // Defence in depth: whatever asks for it (palette, suggestion, Home), an internal screen
        // opens only when the internal space is on, which the commercial app never allows.
        guard NativeInternalSpace.isVisible(command, internalSpace: internalSpace) else { return }
        switch command {
        case .today: selection = .home; homeCommands.removeAll()
        case .missions: selection = .work
        case .academy: selection = .academy; academyRoutes.removeAll()
        case .certifications: selection = .academy; academyRoutes = [.certifications]
        case .security: selection = .intelligence; intelligenceRoutes = [.security]
        case .live: selection = .intelligence; intelligenceRoutes = [.live]
        case .profile: selection = .you
        case .briefing, .guardian, .ecosystem, .github, .workspace, .secondBrain, .playbook,
             .projects, .agents, .evidence, .studio, .release:
            selection = .home
            homeCommands = [command]
        }
    }

    @ViewBuilder private func commandDestination(_ command: NativeCommand) -> some View {
        if NativeInternalSpace.isVisible(command, internalSpace: internalSpace) {
            allowedDestination(command)
        } else {
            EmptyView()   // an internal route pushed in the commercial app shows nothing
        }
    }

    @ViewBuilder private func allowedDestination(_ command: NativeCommand) -> some View {
        switch command {
        case .briefing: NativeBriefingView()
        case .guardian: GuardianAuditsView(language: language)
        case .ecosystem: NativeEcosystemView(language: language)
        case .github: NativeGitHubSnapshotView(language: language, snapshot: $importedGitHubSnapshot)
        case .workspace: NativeWorkspaceView(language: language, missions: missions, saveMission: updateMissionFromSource)
        case .secondBrain: NativeWorkspaceView(language: language, missions: missions, saveMission: updateMissionFromSource, notesOnly: true)
        case .playbook: NativePublicPlaybookView()
        case .projects: NativeEcosystemView(language: language)
        case .agents: NativeEcosystemView(language: language, showAgents: true)
        case .evidence: NativeSkillEvidenceView(language: language)
        case .studio: NativeStudioView(language: language, store: studioStore, profile: profile)
        case .release: NativeReleaseView(language: language)
        case .today, .missions, .academy, .certifications, .live, .security, .profile:
            // These are reached by selecting their own tab, not by pushing.
            EmptyView()
        }
    }

    // A selected goal takes precedence over the generic profile introduction.
    private var homeGoalAsset: String? {
        switch personalGoal {
        case "watch": return profile?.briefingEditorialAsset ?? "ApprovedCity"
        case "job": return "EditorialHumanSupport"
        case "build": return profile == .itPro ? "EditorialServer" : "ApprovedKeyboard"
        case "learn": return profile?.academyEditorialAsset ?? "EditorialLearning"
        default: return nil
        }
    }

    private var homeRoleAsset: String? {
        guard homeGoalAsset == nil else { return nil }
        return profile == .cyberSwitch ? "EditorialArchitecture" : profile?.experience(language.identifier).asset
    }

    private var homeFeaturedAsset: String? { homeGoalAsset ?? homeRoleAsset }

    private var personalHome: AnyView {
        AnyView(VStack(alignment: .leading, spacing: 12) {
            NativePersonalIdentity(language: language)
            if personalGoal == "watch" {
                NavigationLink { NativeBriefingView() } label: {
                    NativeEditorialFeature(title: language.identifier == "fr" ? "Ma veille personnalisée" : "My personalized watch",
                        asset: homeGoalAsset ?? "ApprovedCity", subtitle: NativeProductGuideCopy.instruction(.briefing, language.identifier), icon: "newspaper", height: 164)
                }.buttonStyle(NativeEditorialPressStyle())
            } else if personalGoal == "job" {
                NativeInterviewResume(language: language, profile: profile)
                NavigationLink { NativeCareerGoalView(language: language) } label: {
                    NativeEditorialFeature(title: language.identifier == "fr" ? "Préparer mon avenir professionnel" : "Prepare my career",
                        asset: "EditorialHumanSupport", subtitle: language.identifier == "fr" ? "Relier tes compétences à un objectif professionnel." : "Connect your skills to a career goal.", icon: "target", height: 164)
                }.buttonStyle(NativeEditorialPressStyle())
            } else if personalGoal == "build" {
                Button { openProductGuide(.work) } label: {
                    NativeEditorialFeature(title: language.identifier == "fr" ? "Reprendre mes projets" : "Resume my projects",
                        asset: homeGoalAsset ?? "ApprovedKeyboard", subtitle: NativeProductGuideCopy.instruction(.work, language.identifier), icon: "hammer", height: 164)
                }.buttonStyle(NativeEditorialPressStyle())
            } else if personalGoal == "learn" {
                Button {
                    if personalInterest == "security" { openSuggestion(.academySecurity) }
                    else { openProductGuide(.academy) }
                } label: {
                    NativeEditorialFeature(
                        title: personalInterest == "security"
                            ? (language.identifier == "fr" ? "Apprendre la cybersécurité" : "Learn cybersecurity")
                            : (language.identifier == "fr" ? "Ma prochaine leçon" : "My next lesson"),
                        asset: homeGoalAsset ?? "EditorialLearning", subtitle: NativeProductGuideCopy.instruction(.academy, language.identifier),
                        icon: personalInterest == "security" ? "shield" : "graduationcap", height: 164)
                }.buttonStyle(NativeEditorialPressStyle())
            }
            if let profile {
                if let asset = homeRoleAsset {
                    let experience = profile.experience(language.identifier)
                    Button { launchProfile(profile) } label: {
                        NativeEditorialFeature(title: experience.action, asset: asset,
                            subtitle: experience.outcome, icon: experience.symbol, height: 164)
                    }.buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("native-home-role-primary-\(profile.rawValue)")
                }
                roleNextTool(profile)
            } else if personalLevel == "new" && homeGoalAsset == nil {
                Button { openProductGuide(.academy) } label: {
                    NativeProductRoute(title: language.identifier == "fr" ? "Ma prochaine leçon" : "My next lesson", icon: "graduationcap")
                }.buttonStyle(NativeEditorialPressStyle())
            }
        })
    }

    @ViewBuilder private func roleNextTool(_ role: NativeLearnerProfile) -> some View {
        switch role {
        case .beginner:
            NavigationLink { NativeLearningThreadsView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Mes fils d’apprentissage" : "My learning threads", icon: "book")
            }
        case .student:
            NavigationLink { NativeCareerGoalView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Mon cap professionnel" : "My career goal", icon: "target")
            }
        case .technician:
            NavigationLink { NativeIncidentNotebookView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Diagnostiquer un incident" : "Diagnose an incident", icon: "wrench.and.screwdriver")
            }
        case .developer:
            NavigationLink { NativeSkillEvidenceView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Documenter mes réalisations" : "Document my outcomes", icon: "doc.text")
            }
        case .itPro:
            NavigationLink { NativeVerifiedStatusView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Vérifier mes outils" : "Check my tools", icon: "checkmark.shield")
            }
        case .cyberSwitch:
            NavigationLink { NativeIncidentNotebookView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Analyser un incident" : "Analyze an incident", icon: "shield")
            }
        }
    }

    @AppStorage(NativeAccounts.storageKey(NativeAccounts.personalPlanMinutesKey)) private var homeMinutes = 15
    private enum HomeBlock: Hashable { case suggestions, learning, projects, news, code, evidence }

    private var homeOrder: [HomeBlock] {
        var order: [HomeBlock] = []
        if homeWalkthrough == .missions { order.append(.projects) }
        if homeWalkthrough == .academy { order.append(.learning) }
        switch personalGoal {
        case "job": order += [.evidence, .suggestions]
        case "build": order += [.projects, .code]
        case "watch": order += [.suggestions, .evidence]
        case "learn": order += [.suggestions]
        default: break
        }
        if personalLevel == "new" || homeMinutes <= 10 { order += [.learning, .suggestions] }
        if personalInterest == "security" || personalInterest == "systems" { order.append(.news) }
        switch profile {
        case .developer: order += [.code, .projects, .evidence]
        case .technician, .itPro: order += [.projects, .news, .evidence]
        case .cyberSwitch: order += [.news, .learning, .code]
        case .student, .beginner: order += [.learning, .evidence, .projects]
        case nil: order.append(.suggestions)
        }
        order += [.suggestions, .learning, .projects, .news, .code, .evidence]
        var seen = Set<HomeBlock>()
        return order.filter { block in
            if block == .news && personalGoal == "watch" { return false }
            if block == .learning && personalGoal == "learn" && homeWalkthrough != .academy { return false }
            return seen.insert(block).inserted
        }
    }

    @ViewBuilder private func homeBlock(_ block: HomeBlock) -> some View {
        switch block {
        case .suggestions:
            NativeForYouPanel(language: language, open: openSuggestion, launch: launchProfile,
                              active: selection == .home && homeCommands.isEmpty && !productGuide && !commandSearch && !homeMissionComposer,
                              primaryPresentedAbove: homeRoleAsset != nil ||
                                  (personalGoal == "learn" && profile == .beginner && personalInterest != "security") ||
                                  (personalGoal == "learn" && profile == .cyberSwitch && personalInterest == "security") ||
                                  (personalGoal == "build" && profile == .itPro))
            if profile == nil { NativeProductStartCard(language: language) { pendingGuideDestination = nil; productGuide = true } }
        case .learning:
            if loaded && !failed && selection == .home && homeCommands.isEmpty && homeWalkthrough == .academy {
                NativeHomeWalkthroughTip(step: .academy, language: language) {
                    homeWalkthrough = .finished
                }
            }
            if profile == nil && homeFeaturedAsset != "ApprovedStudent" && personalGoal != "learn" {
            Button { openProductGuide(.academy) } label: {
                NativeEditorialFeature(title: language.text(.openAcademy), asset: "ApprovedStudent",
                                       subtitle: NativeProductGuideCopy.instruction(.academy, language.identifier),
                                       icon: "graduationcap", height: 164)
            }
            .buttonStyle(NativeEditorialPressStyle())
            .accessibilityIdentifier("native-home-open-academy")
            } else {
                Button { openProductGuide(.academy) } label: {
                    NativeProductRoute(title: language.text(.openAcademy), icon: "graduationcap")
                }.buttonStyle(NativeEditorialPressStyle())
                .accessibilityIdentifier("native-home-open-academy")
            }
        case .projects:
            if loaded && !failed && selection == .home && homeCommands.isEmpty && homeWalkthrough == .missions {
                NativeHomeWalkthroughTip(step: .missions, language: language) {
                    homeWalkthrough = .finished
                }
            }
            NativeProductGrid {
                homeMissionsAction
                homeWorkspaceAction
            }
            nextMissionPanel
            NativeTodaySummaryView(language: language,
                                   missions: NativeTodaySummary.missions(missions, loaded: loaded, failed: failed)) { filter in
                missionSearch = ""
                missionFilter = filter
                selection = .work
            }
        case .news:
            NavigationLink {
                NativeBriefingView()
                    .vekaidZoomDestination("home-briefing-tile", in: homeMotion)
            } label: {
                if homeFeaturedAsset == "ApprovedCity" {
                    NativeProductRoute(title: language.text(.dailyBriefing), icon: "newspaper")
                        .vekaidZoomSource("home-briefing-tile", in: homeMotion)
                } else {
                    NativeEditorialFeature(title: language.text(.dailyBriefing), asset: "ApprovedCity",
                                           subtitle: NativeProductGuideCopy.instruction(.briefing, language.identifier),
                                           icon: "newspaper", height: 156)
                        .vekaidZoomSource("home-briefing-tile", in: homeMotion)
                }
            }
            .buttonStyle(NativeEditorialPressStyle())
        case .code:
            Button { openProductGuide(.code) } label: {
                if homeFeaturedAsset == "ApprovedKeyboard" {
                    NativeProductRoute(title: NativeProductGuideDestination.code.title(language),
                                       icon: NativeProductGuideDestination.code.icon)
                } else {
                    NativeEditorialFeature(title: NativeProductGuideDestination.code.title(language),
                                           asset: "ApprovedKeyboard",
                                           subtitle: NativeProductGuideCopy.instruction(.code, language.identifier),
                                           icon: NativeProductGuideDestination.code.icon, height: 156)
                }
            }
            .buttonStyle(NativeEditorialPressStyle())
            .accessibilityIdentifier("native-home-open-code")
        case .evidence:
            NativeTodayEvidenceRow(language: language)
        }
    }

    private var home: some View {
        NativeProductCanvas(ambientMotion: selection == .home && homeCommands.isEmpty) {
            NativeMissionHero(title: NativeEditorialCopy.headline(language),
                              context: language.text(.today),
                              searchLabel: NativeCommandCopy(language).title,
                              profileLabel: language.text(.you),
                              onSearch: {
                                  pendingCommand = nil
                                  commandSearch = true
                              },
                              onProfile: { selection = .you }) {
                EmptyView()
            }
            personalHome
            ForEach(homeOrder, id: \.self) { block in homeBlock(block) }
            NativeHomeCoverageView(language: language, githubImported: importedGitHubSnapshot != nil,
                                   active: selection == .home) {
                intelligenceRoutes.removeAll()
                selection = .intelligence
            }
            quickAccess
        }
        .navigationTitle("VEKAID")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $homeMissionComposer) {
            NavigationStack {
                NativeMissionEditor(mission: Mission(id: homeMissionDraftID, title: ""),
                                    language: language, creating: true) { draft in
                    guard let next = NativeMissionChanges.appendNew(draft, to: missions) else { return false }
                    let saved = save(next, measureNewMission: true)
                    if saved { homeWalkthrough = homeWalkthrough.visitingWork() }
                    return saved
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            homeMissionComposer = false
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .accessibilityLabel(Text(NativeOnboarding.text(.back, locale: language.identifier)))
                        .accessibilityIdentifier("native-home-composer-close")
                    }
                }
            }
            #if os(iOS)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            #endif
        }
    }

    private func openProductGuide(_ destination: NativeProductGuideDestination) {
        switch destination {
        case .academy:
            academyRoutes.removeAll()
            selection = .academy
        case .work:
            missionSearch = ""
            missionFilter = .all
            selection = .work
        case .briefing:
            intelligenceRoutes = [.briefing]
            selection = .intelligence
        case .code:
            intelligenceRoutes = [.code]
            selection = .intelligence
        case .profile:
            selection = .you
        case .live:
            intelligenceRoutes = [.live]
            selection = .intelligence
        }
    }

    private func openHomeMissionComposer() {
        guard canCreateMission else { return }
        homeMissionDraftID = UUID()
        homeMissionComposer = true
    }

    private var homeMissionsAction: some View {
        Button {
            missionSearch = ""
            missionFilter = .all
            selection = .work
        } label: {
            homeRouteLabel(language.text(.missions), icon: "briefcase")
        }
        .buttonStyle(NativeEditorialPressStyle())
        .accessibilityIdentifier("native-home-open-missions")
    }

    private var homeWorkspaceAction: some View {
        NavigationLink {
            NativeWorkspaceView(language: language, missions: missions, saveMission: updateMissionFromSource)
                .vekaidZoomDestination("home-workspace", in: homeMotion)
        } label: {
            homeRouteLabel(language.text(.openWorkspace), icon: "tray.full")
                .vekaidZoomSource("home-workspace", in: homeMotion)
        }
        .buttonStyle(NativeEditorialPressStyle())
        .accessibilityIdentifier("native-home-open-workspace")
    }

    private func homeRouteLabel(_ title: String, icon: String) -> some View {
        Label {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                .accessibilityHidden(true)
        }
        .foregroundStyle(VEKAIDTheme.ink)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: NativeTouchTargets.minimum(48, enlarged: largerTouchTargets), alignment: .leading)
        .vekaidOpticalCard(radius: 14, raised: true)
        .contentShape(Rectangle())
    }

    private var nextMissionPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "scope")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(VEKAIDTheme.accessibleAccent)
                        .frame(width: 46, height: 46)
                        .background(VEKAIDTheme.surface, in: Circle())
                        .accessibilityHidden(true)
                    Text(language.text(.nextAction))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(VEKAIDTheme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                }
                switch NativeMissionNext.resolve(missions, loaded: loaded, failed: failed) {
                case .loading:
                    ProgressView(language.text(.loadingMissions))
                case .unavailable:
                    Text(language.text(.storageProtected)).foregroundStyle(VEKAIDTheme.muted)
                case .empty:
                    Text(language.text(.noActiveMission)).font(.title.weight(.semibold))
                    Text(language.text(.startLocalMission)).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                    Button(action: openHomeMissionComposer) {
                        NativeUXRoute(title: language.text(.newMission), icon: "plus", prominent: true)
                    }
                    .buttonStyle(NativeEditorialPressStyle())
                    .disabled(!canCreateMission)
                    .accessibilityIdentifier("native-home-new-mission")
                case .resume(let mission):
                    HStack(alignment: .top, spacing: 8) {
                        Text(verbatim: mission.title).font(.title2.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button(action: openHomeMissionComposer) {
                            Image(systemName: "plus")
                                .font(.title3.weight(.semibold))
                                .frame(width: NativeTouchTargets.minimum(44, enlarged: largerTouchTargets),
                                       height: NativeTouchTargets.minimum(44, enlarged: largerTouchTargets))
                                .background(VEKAIDTheme.surface, in: Circle())
                        }
                        .buttonStyle(NativeEditorialPressStyle())
                        .disabled(!canCreateMission)
                        .accessibilityLabel(Text(language.text(.newMission)))
                        .accessibilityIdentifier("native-home-new-mission")
                    }
                    Text(language.text(.whyThisMission)).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                    NavigationLink {
                        missionEditor(mission)
                            .vekaidZoomDestination("home-next-mission", in: homeMotion)
                    } label: {
                        NativeUXRoute(title: language.text(.resumeMission), icon: "play.fill", prominent: true)
                            .vekaidZoomSource("home-next-mission", in: homeMotion)
                    }.buttonStyle(NativeEditorialPressStyle())
                }
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Divider().allowsHitTesting(false) }
        .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.84), value: missions.count)
    }

    private var briefingEntry: some View {
        NavigationLink {
            NativeBriefingView()
                .vekaidZoomDestination("home-briefing", in: homeMotion)
        } label: {
            NativeUXRoute(title: language.text(.dailyBriefing), icon: "newspaper")
                .vekaidZoomSource("home-briefing", in: homeMotion)
        }.buttonStyle(NativeEditorialPressStyle())
    }

    private var quickAccess: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language.text(.quickAccess)).font(.headline).accessibilityAddTraits(.isHeader)
            VEKAIDPanel(.quiet) {
                VStack(spacing: 0) {
                    // Refinement lot 4: Work and Academy rows repeated the dock one tap away and were
                    // removed; this row stays because it opens Live directly, which the dock does not.
                    destination(language.text(.openIntel), icon: "antenna.radiowaves.left.and.right", tab: .intelligence)
                    Divider()
                    NavigationLink {
                        NativeUnifiedSearchView(language: language, missions: missions, saveMission: updateMissionFromSource)
                    } label: {
                        quickRow(language.identifier == "fr" ? "Recherche locale" : "Local search", icon: "magnifyingglass")
                    }
                    Divider()
                    NavigationLink { NativePortfolioPreview(language: language, entries: [], startInCV: true) } label: {
                        quickRow(NativeCVCopy.text(.cv, language.identifier), icon: "doc.text")
                    }
                    .accessibilityIdentifier("native-home-cv")
                    NavigationLink { NativeCareerGoalView(language: language) } label: {
                        quickRow(language.identifier == "fr" ? "Cap professionnel" : "Career goal", icon: "target")
                    }
                    Divider()
                    NavigationLink { NativeLearningThreadsView(language: language) } label: {
                        quickRow(language.identifier == "fr" ? "Fils d’apprentissage" : "Learning threads", icon: "point.topleft.down.curvedto.point.bottomright.up")
                    }
                    if profile == .technician || profile == .itPro || profile == .cyberSwitch {
                        Divider()
                        NavigationLink { NativeIncidentNotebookView(language: language) } label: {
                            quickRow(language.identifier == "fr" ? "Carnet d’incidents" : "Incident notebook", icon: "wrench.and.screwdriver")
                        }
                    }
                    if NativeInternalSpace.isOn(internalSpace) {
                        Divider()
                        // Perimeters B and C: VEKAID team tools and the owner's own projects.
                        NavigationLink { GuardianAuditsView(language: language) } label: {
                            quickRow("VEKAID Guardian", icon: "checkmark.shield")
                        }
                        Divider()
                        NavigationLink { NativeEcosystemView(language: language) } label: {
                            quickRow(language.text(.projectsAndAgents), icon: "square.grid.2x2")
                        }
                        Divider()
                        NavigationLink { NativeGitHubSnapshotView(language: language, snapshot: $importedGitHubSnapshot) } label: {
                            quickRow("GitHub", icon: "point.3.connected.trianglepath.dotted")
                        }
                    }
                    // Workspace is already a primary Home action above.
                }.buttonStyle(.plain)
            }
        }
    }

    private func quickRow(_ label: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Label(label, systemImage: icon)
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                .foregroundStyle(VEKAIDTheme.muted).accessibilityHidden(true)
        }
        .frame(minHeight: NativeTouchTargets.minimum(48, enlarged: largerTouchTargets))
        .contentShape(Rectangle())
    }

    private func destination(_ label: String, icon: String, tab: SectionID) -> some View {
        Button {
            if tab == .intelligence { intelligenceRoutes = [.live] }
            selection = tab
        } label: {
            quickRow(label, icon: icon)
        }
    }

    private var canCreateMission: Bool { loaded && !failed && missions.count < NativeMissionChanges.maxCount }
    private var quickMissionReady: Bool { canCreateMission && NativeMissionChanges.title(title) != nil }

    private var work: some View {
        // Keep section metadata bounded: deeply nested SwiftUI types caused a stack
        // guard fault on the main thread while constructing Work before the first frame.
        NativeProductCanvas(ambientMotion: selection == .work, prismForm: .stack) {
            if profile == .beginner || profile == nil {
                workIntroduction
                workRoleProject
            } else {
                workRoleProject
                if let profile { roleNextTool(profile) }
                workIntroduction
            }
            ForEach(workRoleOrder, id: \.self) { section in
                switch section {
                case .summary: workTodaySummary
                case .workspace: workWorkspace
                case .tools: workQuickAccess
                case .missions: workMissionGroup
                case .create: workCreateMission
                case .importData: workImport
                }
            }
            workSecondBrain
            workCareerCenter
        }
        .scrollContentBackground(.hidden)

        .searchable(text: $missionSearch, prompt: Text(language.text(.searchMission)))
        .navigationTitle(language.text(.work))
    }

    private enum WorkRoleSection: Hashable {
        case summary, workspace, tools, missions, create, importData
    }

    private var workRoleOrder: [WorkRoleSection] {
        // Keep every tool available, but make the primary workflow distinct for each role.
        switch profile {
        case .some(.technician): return [.workspace, .tools, .summary, .missions, .create, .importData]
        case .some(.itPro): return [.summary, .workspace, .missions, .tools, .importData, .create]
        case .some(.developer): return [.tools, .create, .missions, .workspace, .summary, .importData]
        case .some(.cyberSwitch): return [.missions, .workspace, .create, .summary, .tools, .importData]
        case .some(.student): return [.create, .summary, .workspace, .missions, .importData, .tools]
        case .some(.beginner): return [.create, .summary, .missions, .workspace, .tools, .importData]
        case nil:
            return personalGoal == "build"
                ? [.tools, .create, .missions, .workspace, .summary, .importData]
                : [.summary, .create, .missions, .importData, .tools, .workspace]
        }
    }

    private var workIntroduction: AnyView {
        AnyView(VStack(alignment: .leading, spacing: 8) {
            Text(profile?.experience(language.identifier).headline ?? (language.identifier == "fr" ? "Organise ton travail de l’objectif au résultat" : "Organize your work from goal to result"))
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(language.identifier == "fr" ? "Une mission est une tâche ou un projet que tu réalises toi-même. VEKAID t’aide à définir la prochaine étape, suivre l’avancement et conserver les résultats." : "A mission is a task or project you carry out yourself. VEKAID helps define the next step, track progress and keep results.")
                .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
            NavigationLink {
                NativeWorkGuide(language: language, canCreate: canCreateMission) { draft in
                    guard let next = NativeMissionChanges.appendNew(draft, to: missions),
                          save(next, measureNewMission: true) else { return false }
                    missionSearch = ""
                    missionFilter = .active
                    return true
                }
            } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Comment utiliser Travail" : "How to use Work", icon: "questionmark.circle",
                                   detail: profile?.project(id: UUID(), locale: language.identifier).title ?? (language.identifier == "fr" ? "Tutoriel, exemple concret et rôle des outils" : "Tutorial, practical example and tool guide"))
            }.buttonStyle(NativeEditorialPressStyle())
                .accessibilityIdentifier("native-work-guide")
        })
    }

    private var workRoleProject: AnyView {
        AnyView(Group {
            if let profile {
                let example = profile.project(id: structuredDraftID, locale: language.identifier)
                let followup = profile.followupProject(id: followupDraftID, locale: language.identifier)
                NativeProductGroup(language.identifier == "fr" ? "Tes projets guidés" : "Your guided projects") {
                    NavigationLink {
                        NativeMissionEditor(mission: example, language: language, creating: true) { draft in
                            guard let next = NativeMissionChanges.appendNew(draft, to: missions),
                                  save(next, measureNewMission: true) else { return false }
                            structuredDraftID = UUID()
                            missionSearch = ""
                            missionFilter = .active
                            return true
                        }
                    } label: {
                        NativeProductRoute(title: example.title, icon: profile.icon,
                                           detail: language.identifier == "fr" ? "Ouvrir le projet guidé, modifier les étapes puis enregistrer" : "Open the guided project, edit the steps and save")
                    }.buttonStyle(NativeEditorialPressStyle())
                        .disabled(!canCreateMission)
                        .accessibilityIdentifier("native-work-role-project-\(profile.rawValue)")
                    NavigationLink {
                        NativeMissionEditor(mission: followup, language: language, creating: true) { draft in
                            guard let next = NativeMissionChanges.appendNew(draft, to: missions),
                                  save(next, measureNewMission: true) else { return false }
                            followupDraftID = UUID()
                            missionSearch = ""
                            missionFilter = .active
                            return true
                        }
                    } label: {
                        NativeProductRoute(title: followup.title, icon: "checklist", detail: followup.outcome)
                    }.buttonStyle(NativeEditorialPressStyle())
                        .disabled(!canCreateMission)
                        .accessibilityIdentifier("native-work-role-followup-\(profile.rawValue)")
                    Button {
                        if profile == .itPro { openSuggestion(.live) }
                        else { launchProfile(profile) }
                    } label: {
                        let experience = profile.experience(language.identifier)
                        NativeProductRoute(title: profile == .itPro
                                           ? (language.identifier == "fr" ? "Superviser mon environnement" : "Monitor my environment")
                                           : experience.action, icon: experience.symbol)
                    }
                    .buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("native-work-role-tool-\(profile.rawValue)")
                }
            }
        })
    }

    private var workTodaySummary: AnyView {
        AnyView(NativeTodaySummaryView(language: language,
                               missions: NativeTodaySummary.missions(missions, loaded: loaded, failed: failed)) { filter in
            missionSearch = ""
            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.84)) { missionFilter = filter }
        })
    }

    private var workCreateMission: AnyView {
        AnyView(VStack(alignment: .leading, spacing: 10) {
            if missions.isEmpty && loaded && !failed {
                Text(NativeCodeRuleBook.text("Crée un objectif concret, ajoute les étapes et vérifie le résultat avant de le terminer.", "Create a concrete goal, add steps and check the result before completing it.", locale: language.identifier))
                    .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                Button {
                    title = profile?.project(id: structuredDraftID, locale: language.identifier).title ?? NativeCodeRuleBook.text("Diagnostiquer une connexion réseau", "Troubleshoot a network connection", locale: language.identifier)
                    workTitleFocused = true
                } label: {
                    Label(NativeCodeRuleBook.text("Préremplir un exemple", "Fill in an example", locale: language.identifier), systemImage: "lightbulb")
                }
                .buttonStyle(.plain)
                .disabled(!canCreateMission || !title.isEmpty)
                .accessibilityIdentifier("native-work-example")
            }
            NavigationLink {
                NativeMissionEditor(mission: Mission(id: structuredDraftID, title: title),
                                    language: language, creating: true) { draft in
                    guard let next = NativeMissionChanges.appendNew(draft, to: missions),
                          save(next, measureNewMission: true) else { return false }
                    title = ""
                    workTitleFocused = false
                    structuredDraftID = UUID()
                    return true
                }
                .vekaidZoomDestination("work-create", in: workMotion)
            } label: {
                NativeUXRoute(title: language.text(.newMission), icon: "square.and.pencil", prominent: !quickMissionReady)
                    .vekaidZoomSource("work-create", in: workMotion)
            }
            .disabled(!canCreateMission)
            .buttonStyle(NativeEditorialPressStyle())
            .accessibilityIdentifier("native-work-create-structured")
            VStack(alignment: .leading, spacing: 5) {
                if !title.isEmpty {
                    Text(language.text(.missionTitle))
                        .font(.footnote)
                        .foregroundStyle(VEKAIDTheme.muted)
                        .accessibilityHidden(true)
                }
                TextField(language.text(.missionTitle), text: $title)
                    .focused($workTitleFocused)
                    .submitLabel(.done)
                    .onSubmit { workTitleFocused = false }
                    .accessibilityIdentifier("native-mission-new-title")
                    .padding(12)
                    .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
            }
            Button {
                guard let value = NativeMissionChanges.title(title),
                      missions.count < NativeMissionChanges.maxCount else { return }
                if save(missions + [Mission(title: value)], measureNewMission: true) {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.84)) {
                        title = ""
                        workTitleFocused = false
                        missionFilter = .active
                        missionSearch = ""
                    }
                }
            } label: {
                Label(language.text(.addMission), systemImage: "plus")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .disabled(!quickMissionReady)
            .vekaidSystemAction(emphasis: quickMissionReady ? .primary : .quiet)
            .accessibilityIdentifier("native-mission-new-save")
            if missions.count >= NativeMissionChanges.maxCount {
                Text(language.text(.missionLimit))
                    .foregroundStyle(.secondary)
            } else if title.utf16.count > NativeMissionChanges.maxTitle {
                Text(language.text(.missionTitleLimit))
                    .foregroundStyle(.secondary)
            }
        })
    }

    private var workImport: AnyView {
        AnyView(VStack(alignment: .leading, spacing: 10) {
            // Keep migration reachable before the potentially unbounded missions list.
            if loaded && !failed {
                NavigationLink {
                    NativeMissionImportView(missions: missions, language: language) { plan in
                        guard let proposal = try? plan.apply(to: missions) else { return false }
                        return save(proposal)
                    }
                } label: {
                    NativeProductRoute(title: NativeMissionImportView.title(language), icon: "square.and.arrow.down")
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native-work-import-missions")
            }
        })
    }

    private var workMissionGroup: AnyView {
        AnyView(NativeProductGroup(language.text(.missions)) {
            NativeMissionFilterControl(language: language, selection: $missionFilter)
            let results = missionFilter.apply(missions, query: missionSearch)
            if loaded && !failed && !missions.isEmpty {
                workCompletionProgress
                if missionFilter != .all || !missionSearch.isEmpty {
                    NativeUXCount(value: results.count, total: missions.count, locale: language.locale)
                        .font(.caption)
                        .foregroundStyle(VEKAIDTheme.muted)
                        .accessibilityIdentifier("native-work-result-count")
                }
            }
            if !loaded && !failed {
                ProgressView(language.text(.loadingMissions))
                    .accessibilityIdentifier("native-work-loading")
            }
            if loaded && !failed && results.isEmpty {
                workMissionEmpty
            }
            if let previous = lastMissionChange, !results.contains(where: { $0.id == previous.id }) {
                AnyView(missionUndoBanner(previous))
            }
            if missionStatusSaveFailed {
                Label(language.text(.storageProtected), systemImage: "exclamationmark.triangle")
                    .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
            }
            workMissionRows(results)
            if failed { Text(language.text(.storageProtected)).foregroundStyle(.secondary) }
        })
    }

    private var workCompletionProgress: AnyView {
        AnyView(VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(language.text(.completedStatus)).font(.subheadline)
                Spacer(minLength: 4)
                NativeUXCount(value: missions.filter { $0.completed }.count,
                              total: missions.count, locale: language.locale)
                    .font(.headline)
            }
            ProgressView(value: Double(missions.filter { $0.completed }.count),
                         total: Double(missions.count))
                .tint(VEKAIDTheme.progress)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("native-work-completion-progress"))
    }

    private var workMissionEmpty: AnyView {
        AnyView(VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                NativeVekCompanion(mood: missions.isEmpty ? .welcome : .searching, size: 48)
                Label(missions.isEmpty ? language.text(.noMissions) : language.text(.noMissionMatches),
                      systemImage: "tray")
                    .font(.headline)
                    .foregroundStyle(VEKAIDTheme.ink)
            }
            if missions.isEmpty {
                Text(language.text(.startLocalMission))
                    .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                Button {
                    workTitleFocused = true
                } label: {
                    Label(language.text(.newMission), systemImage: "plus.circle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .vekaidSystemAction(emphasis: .primary)
                .disabled(!canCreateMission)
                .accessibilityIdentifier("native-work-empty-create")
            } else {
                Button(NativeReleaseQualityCopy.text(.clearFilters, language.identifier)) {
                    missionFilter = .all
                    missionSearch = ""
                }
                .vekaidSystemAction(emphasis: .quiet)
                .accessibilityIdentifier("native-work-reset-search")
            }
        }
        .padding(.vertical, 8))
    }

    private func workMissionRows(_ results: [Mission]) -> AnyView {
        AnyView(LazyVStack(alignment: .leading, spacing: 8) {
            ForEach(results) { mission in
                VStack(alignment: .leading, spacing: 8) {
                    AnyView(missionRow(mission))
                    if let previous = lastMissionChange, previous.id == mission.id {
                        AnyView(missionUndoBanner(previous))
                    }
                }
                .transition(reduceMotion ? .identity : .asymmetric(insertion: .scale(scale: 0.95).combined(with: .opacity), removal: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.84), value: results.map(\.id)))
    }

    private var workCareerCenter: AnyView {
        AnyView(NativeProductGroup(language.identifier == "fr" ? "Carrière" : "Career") {
            NavigationLink { NativeCareerGoalView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Mon objectif professionnel" : "My career goal", icon: "target")
            }
            NavigationLink { NativeSkillEvidenceView(language: language) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Compétences et réalisations" : "Skills and achievements", icon: "checkmark.seal")
            }
            NavigationLink { NativeInterviewPracticeView(language: language, profile: profile) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Préparer un entretien" : "Prepare for an interview", icon: "person.wave.2")
            }
            NavigationLink { NativePortfolioPreview(language: language, entries: [], startInCV: true) } label: {
                NativeProductRoute(title: NativeCVCopy.text(.cv, language.identifier), icon: "doc.text")
            }
            .accessibilityIdentifier("native-career-cv")
            NavigationLink { NativeSkillEvidenceView(language: language, portfolioOnly: true) } label: {
                NativeProductRoute(title: language.identifier == "fr" ? "Portfolio et CV" : "Portfolio and résumé", icon: "person.text.rectangle")
            }
        })
    }

    private var workQuickAccess: AnyView {
        AnyView(NativeProductGroup(language.text(.quickAccess)) {
            // The user's own repositories through the read-only GitHub App; absent from builds
            // without its public client ID and slug, so no entry point can fail by design.
            if let gitHubApp = GitHubApp.Configuration.bundled() {
                NavigationLink {
                    GitHubAppView(language: language, config: gitHubApp) { mission in
                        missions.count < NativeMissionChanges.maxCount && save(missions + [mission], measureNewMission: true)
                    }
                } label: {
                    Label(GitHubAppCopy.text(.title, language.identifier), systemImage: "point.3.connected.trianglepath.dotted")
                }.accessibilityIdentifier("native-work-github-app")
            }
            if NativeInternalSpace.isOn(internalSpace) {   // the owner's pull requests: perimeter C
                NavigationLink { NativeWorkBoardView(language: language) } label: {
                    Label(NativeWorkBoardCopy.text(.title, language.identifier), systemImage: "list.bullet.rectangle")
                }.accessibilityIdentifier("native-work-board-open")
            }
            NativeProductGrid {
                NavigationLink {
                    NativeStudioView(language: language, store: studioStore, profile: profile)
                        .vekaidZoomDestination("studio", in: workMotion)
                } label: {
                    NativeEditorialFeature(title: "Studio", asset: "ApprovedMetal", subtitle: language.identifier == "fr" ? "Organiser des projets créatifs" : "Plan creative projects", icon: "film", height: 124)
                        .vekaidZoomSource("studio", in: workMotion)
                }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("native-work-studio-open")
                NavigationLink {
                    NativeReleaseView(language: language)
                        .vekaidZoomDestination("release", in: workMotion)
                } label: {
                    NativeEditorialFeature(title: "Release & Discover", asset: "ApprovedSilver", subtitle: language.identifier == "fr" ? "Préparer une publication" : "Prepare a release", icon: "checklist", height: 124)
                        .vekaidZoomSource("release", in: workMotion)
                }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("native-work-release-open")
            }
        })
    }

    private var workWorkspace: AnyView {
        AnyView(NavigationLink {
            NativeWorkspaceView(language: language, missions: missions, saveMission: updateMissionFromSource)
        } label: {
            if let profile {
                NativeProductRoute(title: language.text(.openWorkspace), icon: "tray.full",
                                   detail: language.identifier == "fr" ? "Outils et modèles · " + profile.name(language.identifier) : "Tools and templates · " + profile.name(language.identifier))
            } else {
                NativeEditorialFeature(title: language.text(.openWorkspace), asset: "ApprovedKeyboard",
                                       subtitle: language.identifier == "fr" ? "Organiser et retrouver tes ressources locales" : "Organize and find your local resources", icon: "tray.full", height: 148)
            }
        }.buttonStyle(NativeEditorialPressStyle()))
    }

    private var workSecondBrain: AnyView {
        AnyView(NavigationLink {
            NativeWorkspaceView(language: language, missions: missions, saveMission: updateMissionFromSource, notesOnly: true)
        } label: {
            NativeProductRoute(title: "Second Brain", icon: "book", detail: language.identifier == "fr" ? "Tes notes et connaissances personnelles" : "Your personal notes and knowledge")
        }.buttonStyle(.plain))
    }

    private func missionUndoBanner(_ previous: Mission) -> some View {
        HStack(alignment: .center, spacing: 12) {
            NativeVekCompanion(mood: previous.completed ? .encouragement : .complete, size: 48)
                .id(previous.id)
            VStack(alignment: .leading, spacing: 4) {
                Text(previous.completed ? language.text(.activeStatus) : language.text(.completedStatus))
                    .font(.caption.weight(.semibold)).foregroundStyle(VEKAIDTheme.accessibleAccent)
                Text(verbatim: previous.title).font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(NativeUXText.undo(language.identifier)) { undoMission(previous) }
                .vekaidSystemAction(emphasis: .quiet)
                .accessibilityIdentifier("native-mission-undo")
        }
        .padding(12)
        .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 16))
        .transition(reduceMotion ? .identity : .move(edge: .top).combined(with: .opacity))

    }

    private func missionRow(_ mission: Mission) -> some View {
        HStack(spacing: 10) {
            Button {
                toggleMission(mission)
            } label: {
                ZStack {
                    Circle().strokeBorder(VEKAIDTheme.accessibleAccent, lineWidth: 2)
                    if mission.completed {
                        Circle().fill(VEKAIDTheme.accessibleAccent)
                            .transition(.scale.combined(with: .opacity))
                        Image(systemName: "checkmark").font(.body.weight(.bold))
                            .foregroundStyle(VEKAIDTheme.onPaper)
                    }
                }
                .frame(width: 27, height: 27)
                .frame(width: NativeTouchTargets.minimum(48, enlarged: largerTouchTargets),
                       height: NativeTouchTargets.minimum(48, enlarged: largerTouchTargets))
                .contentShape(Rectangle())
            }
            .buttonStyle(NativeEditorialPressStyle())
            .disabled(failed || !loaded)
            .accessibilityLabel(language.text(.completedStatus))
            .accessibilityValue(mission.title)
            .accessibilityAddTraits(mission.completed ? [.isSelected] : [])
            .accessibilityIdentifier("native-mission-status-" + mission.id.uuidString)

            NavigationLink {
                missionEditor(mission)
                    .vekaidZoomDestination(mission.id, in: workMotion)
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: mission.title).font(.headline)
                            .fixedSize(horizontal: false, vertical: true)
                        if let preview = mission.workPreview {
                            Text(verbatim: preview).font(.subheadline)
                                .foregroundStyle(VEKAIDTheme.muted)
                                .lineLimit(systemTextSize.isAccessibilitySize ? nil : 2)
                        }
                        Text(mission.completed ? language.text(.completedStatus) : language.text(.activeStatus))
                            .font(.caption).foregroundStyle(VEKAIDTheme.muted)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                        .foregroundStyle(VEKAIDTheme.accessibleAccent).accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(Rectangle())
                .vekaidZoomSource(mission.id, in: workMotion)
            }
            .buttonStyle(NativeEditorialPressStyle()).disabled(failed)
        }
        .padding(.vertical, 4)
        .overlay(alignment: .bottom) { Divider().allowsHitTesting(false) }
        .contextMenu {
            Button { toggleMission(mission) } label: {
                Label(mission.completed ? language.text(.activeStatus) : language.text(.completedStatus),
                      systemImage: mission.completed ? "arrow.uturn.backward" : "checkmark.circle")
            }
            .disabled(!loaded || failed)
        }
    }

    private func toggleMission(_ mission: Mission) {
        guard let index = missions.firstIndex(where: { $0.id == mission.id }),
              missions[index] == mission else { return }
        var next = missions
        next[index].completed.toggle()
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.78)) {
            missionStatusSaveFailed = !save(next)
            if !missionStatusSaveFailed { lastMissionChange = mission }
        }
        #if canImport(UIKit)
        if !missionStatusSaveFailed { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        #endif
    }

    private func undoMission(_ previous: Mission) {
        var expected = previous
        expected.completed.toggle()
        guard let index = missions.firstIndex(where: { $0.id == previous.id }),
              missions[index] == expected else {
            lastMissionChange = nil
            return
        }
        var next = missions
        next[index] = previous
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.82)) {
            missionStatusSaveFailed = !save(next)
            if !missionStatusSaveFailed { lastMissionChange = nil }
        }
    }

    private func createThreadMission(_ draft: Mission) -> Bool {
        guard loaded, !failed, let next = NativeMissionChanges.appendNew(draft, to: missions) else { return false }
        return save(next, measureNewMission: true)
    }

    private func updateMissionFromSource(_ original: Mission, _ updated: Mission) -> Bool {
        guard original.id == updated.id,
              let i = missions.firstIndex(where: { $0.id == original.id }),
              missions[i] == original else { return false }
        var next = missions
        next[i] = updated
        return save(next)
    }

    private func missionEditor(_ mission: Mission) -> some View {
        NativeMissionEditor(mission: mission, language: language) { updated in
            updateMissionFromSource(mission, updated)
        }
    }

    private func accessibleSwitch(_ title: String, isOn: Binding<Bool>, identifier: String) -> some View {
        #if os(iOS)
        return HStack(spacing: 12) {
            Text(title)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            NativePreferenceSwitch(isOn: isOn, title: title, identifier: identifier)
                .frame(width: 62, height: 44)
        }
        #else
        return Toggle(title, isOn: isOn)
            .accessibilityIdentifier(identifier)
        #endif
    }

    private var settings: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                NativePersonalIdentity(language: language)
                NavigationLink {
                    NativePersonalSetup(language: language, editing: true) {}
                } label: {
                    Label(language.identifier == "fr" ? "Personnaliser mon expérience" : "Personalize my experience", systemImage: "slider.horizontal.3")
                }
            }
            #if os(iOS)
            Section {
                NativeDeviceLockSetting(language: language)
            } header: {
                Text(language.identifier == "fr" ? "Sécurité de cet appareil" : "Device security")
            }
            #endif
            Section {
                NavigationLink { NativeVerifiedStatusView(language: language) } label: {
                    Label(language.identifier == "fr" ? "État vérifié" : "Verified status", systemImage: "checkmark.shield")
                }
                .accessibilityIdentifier("native-verified-status")
            }
            if let profile {
                Section {
                    NavigationLink {
                        NativePersonalSetup(language: language, editing: true) {}
                    } label: {
                        NativeProductRoute(title: profile.name(language.identifier), icon: profile.icon,
                            detail: NativeLearnerProfileCopy.text(.change, language.identifier))
                    }
                    roleNextTool(profile)
                } header: {
                    Text(NativeLearnerProfileCopy.text(.forYou, language.identifier))
                }
            }
            Section {
                // Account, Premium, privacy and support (commercial rectification P0).
                NavigationLink {
                    NativeAccountCenterView(language: language)
                        .vekaidZoomDestination("profile-account", in: profileMotion)
                } label: {
                    HStack(alignment: .center, spacing: 15) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.largeTitle.weight(.light))
                            .foregroundStyle(VEKAIDTheme.ink)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(NativeCommerceCopy.text(.accountTitle, language.identifier))
                                .font(.title2.weight(.semibold))
                            if let account = NativeAccountRegistry.active() {
                                Text(NativeCommerceCopy.text(.signedInWith, language.identifier) + " " +
                                     account.links.map { NativeSignInView.providerName($0.provider, language) }.joined(separator: ", "))
                                    .font(.subheadline)
                                    .foregroundStyle(VEKAIDTheme.ink)
                            } else {
                                Text(NativeCommerceCopy.text(.guestMode, language.identifier))
                                    .font(.subheadline)
                                    .foregroundStyle(VEKAIDTheme.muted)
                                Text(NativeCommerceCopy.text(.signInAction, language.identifier))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VEKAIDTheme.accessibleAccent)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
                    .foregroundStyle(VEKAIDTheme.ink)
                    .contentShape(Rectangle())
                    .vekaidZoomSource("profile-account", in: profileMotion)
                }
                .accessibilityIdentifier("native-account-center")
                NavigationLink {
                    NativeLocalProfileView(language: language)
                        .vekaidZoomDestination("local-profile", in: profileMotion)
                } label: {
                    Label(NativeProfileCopy.text(.title, language.identifier), systemImage: "person.crop.circle")
                        .vekaidZoomSource("local-profile", in: profileMotion)
                }
                NavigationLink {
                    GitHubAuthView(language: language)
                } label: {
                    Label(NativeProfileCopy.text(.github, language.identifier), systemImage: "person.badge.key")
                }
            }
            Section {
                NativeTodaySummaryView(language: language,
                                       missions: NativeTodaySummary.missions(missions, loaded: loaded, failed: failed)) { filter in
                    missionSearch = ""
                    missionFilter = filter
                    selection = .work
                }
                NativeTodayEvidenceRow(language: language, inList: true)
            }
            Button { pendingGuideDestination = nil; productGuide = true } label: {
                Label(NativeOnboarding.guideTitle(language.identifier), systemImage: "book.closed")
            }
            .accessibilityIdentifier("native-profile-guide")
            Button {
                homeWalkthrough = .missions
                homeCommands.removeAll()
                selection = .home
            } label: {
                Label(NativeHomeWalkthrough.replayTitle(language.identifier), systemImage: "questionmark.circle")
            }
            .accessibilityIdentifier("native-profile-replay-walkthrough")
            NavigationLink {
                NativeAcademyReminderView(language: language)
            } label: {
                Label(NativeLaunchCopy.text(.reminders, language.identifier), systemImage: "bell")
            }
            .accessibilityIdentifier("native-profile-reminders")
            NativeLanguageSettings(selection: $preferredLanguage, language: language)
            VEKAIDSection(language.text(.accessibility)) {
                Picker(NativeTextScale.text(.title, locale: language.identifier), selection: $textScale) {
                    ForEach(NativeTextScale.allCases, id: \.self) { choice in
                        Text(NativeTextScale.text(choice.label, locale: language.identifier)).tag(choice)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("native-text-scale")
                Text(NativeTextScale.text(.floorHint, locale: language.identifier))
                    .font(.footnote).foregroundStyle(.secondary)
                accessibleSwitch(NativeTextScale.text(.contrast, locale: language.identifier),
                                 isOn: $appIncreasedContrast, identifier: "native-high-contrast")
                Toggle(language.text(.reduceMotion), isOn: $appReduceMotion)
                Toggle(NativeTouchTargets.title(language.identifier), isOn: $largerTouchTargets)
                    .accessibilityIdentifier("native-larger-touch-targets")
                accessibleSwitch(NativeReadingMode.label(language.identifier),
                                 isOn: $simplifiedReading, identifier: "native-simplified-reading")
                Button(NativeTouchTargets.resetTitle(language.identifier)) {
                    textScale = .system
                    appIncreasedContrast = false
                    appReduceMotion = false
                    largerTouchTargets = false
                    simplifiedReading = false
                }
                .accessibilityIdentifier("native-reset-accessibility")
                .disabled(textScale == .system && !appIncreasedContrast && !appReduceMotion && !largerTouchTargets && !simplifiedReading)
                if systemReduceMotion {
                    Text(language.text(.systemReduceMotion))
                        .foregroundStyle(.secondary)
                }
            }
            VEKAIDSection(language.text(.data)) {
                NavigationLink {
                    NativeWorkspaceView(language: language, missions: missions, saveMission: updateMissionFromSource)
                } label: {
                    Label(language.text(.workspaceMigration), systemImage: "tray.full")
                }
                Text(language.text(.separateStorage))
                    .foregroundStyle(.secondary)
            }
            NativeLocalContinuitySection(language: language,
                                         missions: failed ? .unavailable : (loaded ? .count(missions.count) : .loading))
            if NativeInternalSpace.isAvailable {   // internal app only: absent from the commercial app
                Section {
                    accessibleSwitch(NativeInternalSpace.title(language.identifier),
                                     isOn: $internalSpace, identifier: "native-internal-space")
                    Text(NativeInternalSpace.footnote(language.identifier))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            NavigationLink {
                NativeUpdateCenterView(language: language)
            } label: {
                Label(NativeUpdateCenter.text(.title, language.identifier), systemImage: "arrow.triangle.2.circlepath")
            }
            .accessibilityIdentifier("native-update-center")
            if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
               let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
                LabeledContent("VEKAID", value: "\(version) (\(build))")
                    .accessibilityIdentifier("native-app-version")
            }
        }.navigationTitle(language.text(.you))
    }

    /// Studio reads and adds missions through RootView only: one writer for the store.
    private var studioStore: NativeStudioMissions {
        NativeStudioMissions(missions: missions, available: loaded && !failed, update: updateMissionFromSource) { mission in
            guard let next = NativeMissionChanges.appendNew(mission, to: missions) else { return false }
            return save(next, measureNewMission: true)
        }
    }

    private func currentMissionData() -> Data? {
        guard missionOwner.matchesCurrent(),
              missionStorageKey == NativeAccounts.storageKey("vekaid.native.missions.v1") else { return nil }
        guard let raw = UserDefaults.standard.object(forKey: missionStorageKey) else { return Data() }
        return raw as? Data
    }

    private func refreshMissionSnapshot() {
        guard let data = currentMissionData() else { failed = true; return }
        guard data != missionBaseline || failed else { return }
        do {
            let decoded = data.isEmpty ? [Mission]() : try JSONDecoder().decode([Mission].self, from: data)
            guard Set(decoded.map(\.id)).count == decoded.count else { failed = true; return }
            missions = decoded
            missionBaseline = data
            failed = false
        } catch { failed = true }
    }

    private func save(_ proposal: [Mission], measureNewMission: Bool = false) -> Bool {
        guard loaded, !failed, let baseline = missionBaseline,
              Set(proposal.map(\.id)).count == proposal.count else { return false }
        guard currentMissionData() == baseline else {
            refreshMissionSnapshot()
            return false
        }
        do {
            let bytes = try JSONEncoder().encode(proposal)
            guard bytes.count <= 5_000_000 else { return false }
            let added = measureNewMission && proposal.count == missions.count + 1
            stored = bytes
            guard currentMissionData() == bytes else { refreshMissionSnapshot(); return false }
            missionBaseline = bytes
            missions = proposal
            if added { NativeProductMetrics().record(.missionCreated) }
            return true
        } catch { failed = true; return false }
    }
}

private struct NativeMissionFilterControl: View {
    let language: NativeShellLocale
    @Binding var selection: NativeMissionFilter
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast

    private let filters = NativeMissionFilter.allCases
    private var opaque: Bool { reduceTransparency || systemContrast == .increased || appContrast }
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                Picker(language.text(.missionFilter), selection: $selection) {
                    ForEach(filters) { filter in
                        Text(title(filter)).tag(filter)
                    }
                }
            } else {
                segments
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel(language.text(.missionFilter))
                    .accessibilityValue(title(selection))
            }
        }
        .accessibilityIdentifier("native-mission-filter")
    }

    private var segments: some View {
        HStack(spacing: 0) {
            ForEach(filters) { filter in
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.84)) {
                        selection = filter
                    }
                } label: {
                    Text(title(filter))
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == filter ? [.isSelected] : [])
                .accessibilityIdentifier("native-mission-filter-" + filter.rawValue)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(3)
        .background {
            let track = RoundedRectangle(cornerRadius: 16, style: .continuous)
            ZStack {
                if opaque {
                    track.fill(VEKAIDTheme.Elevation.primary.color)
                } else {
                    VEKAIDSystemGlassTrack(shape: track)
                }
                if opaque || !VEKAIDSystemGlass.available {
                    track.strokeBorder(.white.opacity(opaque ? 0.65 : 0.18))
                }
                let index = filters.firstIndex(of: selection) ?? 0
                let visualIndex = direction == .rightToLeft ? filters.count - 1 - index : index
                let indicator = NativeMissionFilterHighlight(position: CGFloat(visualIndex), count: filters.count)
                // The chosen filter: a deep titanium segment; neutral and stronger with Increase Contrast.
                indicator.fill(opaque ? Color(white: 0.30) : VEKAIDTheme.selectedFill)
                indicator.stroke(.white.opacity(opaque ? 0.85 : 0.36), lineWidth: 1)
            }
            .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.85), value: selection)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }

    private func title(_ filter: NativeMissionFilter) -> String {
        switch filter {
        case .all: language.text(.allMissions)
        case .active: language.text(.activeStatus)
        case .done: language.text(.completedStatus)
        }
    }
}

private struct NativeMissionFilterHighlight: Shape {
    var position: CGFloat
    let count: Int

    var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let track = rect.insetBy(dx: 3, dy: 3)
        let segmentWidth = track.width / CGFloat(count)
        let index = min(max(position, 0), CGFloat(count - 1))
        let distanceFromCenter = abs(index - index.rounded())
        let width = segmentWidth * (1 + 0.60 * distanceFromCenter)
        let center = track.minX + (index + 0.5) * segmentWidth
        let highlight = CGRect(x: center - width / 2, y: track.minY, width: width, height: track.height)
        return RoundedRectangle(cornerRadius: 13, style: .continuous).path(in: highlight)
    }
}

#if os(iOS)
// Put the localized name on the UIKit switch itself. SwiftUI's List can
// otherwise expose a full-width accessibility switch even when the Toggle is
// placed in an intrinsically sized frame; that frame does not match hit testing.
struct NativePreferenceSwitch: UIViewRepresentable {
    @Binding var isOn: Bool
    let title: String
    let identifier: String

    final class Control: UISwitch {
        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            let dx = max(0, (44 - bounds.width) / 2)
            let dy = max(0, (44 - bounds.height) / 2)
            return bounds.insetBy(dx: -dx, dy: -dy).contains(point)
        }
    }

    @MainActor
    final class Coordinator: NSObject {
        var selection: Binding<Bool>
        init(_ selection: Binding<Bool>) { self.selection = selection }

        @objc func changed(_ sender: UISwitch) {
            selection.wrappedValue = sender.isOn
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator($isOn) }

    func makeUIView(context: Context) -> UIView {
        let host = UIView()
        host.isAccessibilityElement = false
        let control = Control()
        control.translatesAutoresizingMaskIntoConstraints = false
        control.accessibilityIdentifier = identifier
        control.accessibilityLabel = title
        control.setOn(isOn, animated: false)
        control.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        host.addSubview(control)
        NSLayoutConstraint.activate([
            control.centerXAnchor.constraint(equalTo: host.centerXAnchor),
            control.centerYAnchor.constraint(equalTo: host.centerYAnchor)
        ])
        return host
    }

    func updateUIView(_ host: UIView, context: Context) {
        context.coordinator.selection = $isOn
        guard let control = host.subviews.first as? Control else { return }
        control.accessibilityIdentifier = identifier
        control.accessibilityLabel = title
        if control.isOn != isOn { control.setOn(isOn, animated: false) }
    }
}
#endif

