import SwiftUI
#if os(iOS)
import PhotosUI
import UIKit
import ImageIO
#endif

struct NativeOnboardingView: View {
    let language: NativeShellLocale
    let finish: (NativeOnboarding.Goal?) -> Void
    let guideOnly: Bool

    init(language: NativeShellLocale, guideOnly: Bool = false,
         finish: @escaping (NativeOnboarding.Goal?) -> Void) {
        self.language = language
        self.guideOnly = guideOnly
        self.finish = finish
    }

    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var choosingGoal = false
    @State private var showValues = false
    /// The sheet is driven by the requested mode itself, so it always opens in that mode
    /// (with a separate flag it opened in the previous mode: run 49425274214, Arabic journey).
    @State private var signInRequest: NativeSignInView.Mode?
    @State private var page = 0
    @State private var revealed = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var pagerHeight = 240.0

    private func showGoals(_ value: Bool) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)) {
            choosingGoal = value
        }
    }
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false

    private func copy(_ key: NativeOnboarding.TextKey) -> String {
        NativeOnboarding.text(key, locale: language.identifier)
    }

    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }

    private func commerce(_ key: NativeCommerceCopy.Key) -> String {
        NativeCommerceCopy.text(key, language.identifier)
    }

    var body: some View {
        ScrollViewReader { reader in
        ScrollView {
            VStack(alignment: .leading, spacing: VEKAIDTheme.sectionGap) {
                Color.clear.frame(height: 0).id("onboarding-top").accessibilityHidden(true)
                if guideOnly {
                    introductionGuide
                } else if choosingGoal {
                    wordmark
                    goalPicker.transition(reduceMotion ? .identity : .move(edge: .trailing).combined(with: .opacity))
                } else {
                    welcome.transition(reduceMotion ? .identity : .move(edge: .leading).combined(with: .opacity))
                }
            }
            .padding(VEKAIDTheme.pageInset)
            .padding(.vertical, 16)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .onChange(of: choosingGoal) { _ in
            reader.scrollTo("onboarding-top", anchor: .top)
        }
        .clipped()
        }
        .background { VEKAIDAtmosphere(animated: !guideOnly && signInRequest == nil) }
        .sheet(item: $signInRequest) { mode in
            NativeSignInView(language: language, mode: mode) { signedIn in
                signInRequest = nil
                if signedIn { finish(nil) }
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.86).delay(0.08)) {
                revealed = true
            }
        }
    }

    private var introductionGuide: some View {
        VStack(alignment: .leading, spacing: VEKAIDTheme.sectionGap) {
            wordmark
            HStack(alignment: .center, spacing: 12) {
                heading(.headline, id: "native-guide-headline")
                Spacer(minLength: 0)
                NativeVekCompanion(mood: .welcome, size: 78, active: signInRequest == nil)
            }
            Text(copy(.description))
                .font(.body)
                .foregroundStyle(VEKAIDTheme.muted)
            values
        }
        .accessibilityIdentifier("native-guide-content")
    }

    private var wordmark: some View {
        HStack(spacing: 10) {
            // VEKAIDMark is an open path. Filling it closes the V into a triangle.
            VEKAIDMark()
                .stroke(VEKAIDMark.silver,
                        style: StrokeStyle(lineWidth: 26 * 18 / 160, lineCap: .round, lineJoin: .round))
                .frame(width: 26, height: 26)
            Text("VEKAID")
                .font(.subheadline.monospaced().weight(.semibold))
                .tracking(4)
                .foregroundStyle(VEKAIDTheme.muted)
        }
        .accessibilityHidden(true)
    }

    /// The native welcome: three documentary photo-led values, one promise, three
    /// swipeable values, then the choice. Motion is a single settle; Reduce Motion shows the
    /// final pose at once.
    private var welcome: some View {
        VStack(alignment: .leading, spacing: 22) {
            wordmark
            VStack(alignment: .leading, spacing: 10) {
                Text(commerce(.welcomeTag).uppercased(with: language.locale))
                    .font(.caption.weight(.semibold))
                    .tracking(language.identifier == "zh-Hans" || language.identifier == "ja" || language.identifier == "ko" || language.isRightToLeft ? 0 : 1.6)
                    // Silver, not titanium: blue marks what can be tapped or what progresses (HIG, Color).
                    .foregroundStyle(VEKAIDTheme.metallicHighlight)
                    .accessibilityHidden(true)
                HStack(alignment: .center, spacing: 12) {
                    heading(.headline, id: "native-onboarding-welcome")
                    Spacer(minLength: 0)
                    NativeVekCompanion(mood: .welcome, size: 78, active: signInRequest == nil)
                }
                Text(copy(.description))
                    .font(.title3)
                    .foregroundStyle(VEKAIDTheme.muted)
            }
            .opacity(revealed ? 1 : 0)
            .offset(y: revealed || reduceMotion ? 0 : 14)
            // Make the available entry routes directly visible; optional discovery follows.
            VStack(spacing: 4) {
                Button { showGoals(true) } label: {
                    Label(copy(.choose), systemImage: "arrow.forward")
                        .frame(maxWidth: .infinity)
                }
                .vekaidSystemAction(emphasis: .primary)
                .accessibilityIdentifier("native-onboarding-choose")
                .padding(.bottom, 12)
                Button { finish(nil) } label: {
                    Text(copy(.explore)).frame(maxWidth: .infinity)
                }
                .vekaidSystemAction(emphasis: .quiet)
                .accessibilityIdentifier("native-onboarding-explore")
                Divider().padding(.vertical, 4)
                Button { signInRequest = .createAccount } label: {
                    Text(commerce(.createAccount)).frame(maxWidth: .infinity)
                }
                .vekaidSystemAction(emphasis: .quiet)
                .accessibilityIdentifier("native-onboarding-create")
                Button(commerce(.signInAction)) { signInRequest = .signIn }
                    .vekaidSystemAction(emphasis: .quiet)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .accessibilityIdentifier("native-onboarding-sign-in")
            }
            .controlSize(.large)
            .opacity(revealed ? 1 : 0)
            // The original photo-led pages remain available, but are no longer the default lesson.
            Button {
                showValues.toggle()
            } label: {
                HStack {
                    Text(NativeOnboarding.guideTitle(language.identifier))
                    Spacer(minLength: 8)
                    Image(systemName: showValues ? "chevron.up" : "chevron.down")
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("native-onboarding-optional-overview")
            .accessibilityAddTraits(showValues ? .isSelected : [])
            .opacity(revealed || reduceMotion ? 1 : 0)
            if showValues {
                values
            }
            
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            wordmark
                .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
    }

    private let pages: [(icon: String, title: NativeCommerceCopy.Key, body: NativeCommerceCopy.Key)] = [
        ("graduationcap", .page1Title, .page1Body),
        ("checklist", .page2Title, .page2Body),
        ("newspaper", .page3Title, .page3Body)
    ]

    /// Three values. At accessibility text sizes they stack, so nothing is cut by a fixed height.
    private var values: some View {
        VStack(spacing: 0) {
            valuePages
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("native-onboarding-values")
    }

    @ViewBuilder private var valuePages: some View {
        if typeSize.isAccessibilitySize {
            VEKAIDPanel {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(pages.indices, id: \.self) { index in valuePage(index) }
                }
            }
        } else {
            VStack(spacing: 12) {
                Group {
                    if reduceMotion {
                        valueFeature(page)
                    } else {
                        TabView(selection: $page) {
                            ForEach(pages.indices, id: \.self) { index in
                                valueFeature(index).tag(index)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                    }
                }
                .frame(height: pagerHeight + 2 * VEKAIDTheme.cardInset)
                .accessibilityElement(children: .contain)
                HStack(spacing: 8) {
                    pageControl(-1)
                    Spacer(minLength: 0)
                    ForEach(pages.indices, id: \.self) { index in
                        Button {
                            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8)) {
                                page = index
                            }
                        } label: {
                            Capsule()
                                .fill(index == page ? VEKAIDTheme.accent : VEKAIDTheme.metallicHighlight)
                                .frame(width: index == page ? 22 : 7, height: 7)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(commerce(pages[index].title)))
                        .accessibilityAddTraits(index == page ? .isSelected : [])
                    }
                    Spacer(minLength: 0)
                    pageControl(1)
                }
                .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.75), value: page)
                NativeUXCount(value: page + 1, total: pages.count, locale: language.locale)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(VEKAIDTheme.muted)
                    .accessibilityIdentifier("native-onboarding-page-count")
            }
        }
    }

    private func valueFeature(_ index: Int) -> some View {
        NativeEditorialFeature(title: commerce(pages[index].title),
                               asset: ["ApprovedStudent", "ApprovedKeyboard", "ApprovedCity"][index],
                               subtitle: commerce(pages[index].body), icon: pages[index].icon,
                               height: 186, showsArrow: false)
            .padding(.horizontal, 2)
    }

    private func pageControl(_ step: Int) -> some View {
        let target = page + step
        let valid = pages.indices.contains(target)
        return Button {
            guard valid else { return }
            withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.86)) {
                page = target
            }
        } label: {
            Image(systemName: step < 0 ? "chevron.backward" : "chevron.forward")
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(VEKAIDTheme.surfaceRaised, in: Circle())
        }
        .buttonStyle(NativeEditorialPressStyle())
        .disabled(!valid)
        .accessibilityLabel(Text(valid ? commerce(pages[target].title) : commerce(pages[page].title)))
        .accessibilityIdentifier(step < 0 ? "native-onboarding-previous" : "native-onboarding-next")
    }

    private func valuePage(_ index: Int) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: pages[index].icon)
                .font(.title2.weight(.light))
                .foregroundStyle(VEKAIDMark.silver)
                .frame(width: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(commerce(pages[index].title))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(commerce(pages[index].body))
                    .font(.subheadline)
                    .foregroundStyle(VEKAIDTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var goalPicker: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { showGoals(false) } label: {
                Label(copy(.back), systemImage: "chevron.backward")
                    .frame(minHeight: 44)
            }
            .vekaidSystemAction(emphasis: .quiet)
            .accessibilityIdentifier("native-onboarding-back")
            heading(.question, id: "native-onboarding-goal-question")
            Text(copy(.optional)).foregroundStyle(VEKAIDTheme.muted)
            VStack {
                VStack(spacing: 8) {
                    ForEach(NativeInternalSpace.onboardingGoals(internalSpace: internalSpace), id: \.self) { goal in
                        Button { finish(goal) } label: {
                            NativeUXRoute(title: NativeOnboarding.title(goal, locale: language.identifier),
                                          icon: goal.icon)
                        }
                        .buttonStyle(NativeEditorialPressStyle())
                        .accessibilityIdentifier("native-onboarding-goal-\(goal.rawValue)")
                    }
                }
            }
            Button(copy(.skip)) { finish(nil) }
                .vekaidSystemAction(emphasis: .quiet)
                .accessibilityIdentifier("native-onboarding-skip")
        }
    }

    private func benefit(_ goal: NativeOnboarding.Goal) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: goal.icon)
                .foregroundStyle(VEKAIDTheme.muted)
                .accessibilityHidden(true)
            Text(NativeOnboarding.title(goal, locale: language.identifier))
                .font(.body.weight(.medium))
                .multilineTextAlignment(.leading)
        }
    }

    private func heading(_ key: NativeOnboarding.TextKey, id: String) -> some View {
        Text(copy(key))
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(id)
    }
}



// Account-scoped, optional setup. Every selection is persisted immediately; Skip never erases it.
struct NativePersonalSetup: View {
    static let levelKey = "vekaid.native.personal.level.v1"
    static let interestKey = "vekaid.native.personal.interest.v1"
    static let goalKey = "vekaid.native.personal.goal.v1"
    static let avatarKey = "vekaid.native.personal.avatar.v1"
    let language: NativeShellLocale
    var editing = false
    let finish: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @AppStorage(NativeAccounts.storageKey(NativeLearnerProfile.storageKey)) private var role = ""
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.levelKey)) private var level = ""
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.interestKey)) private var interest = ""
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.goalKey)) private var objective = ""
    @AppStorage(NativeAccounts.storageKey(NativeAccounts.personalPlanMinutesKey)) private var minutes = 15
    @AppStorage(NativeAccounts.storageKey(NativeLocalProfile.storageKey)) private var profileData = Data()
    @State private var alias = ""
    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private var headings: [String] { [
        tr("Quel est ton profil ?", "What describes you?"),
        tr("Où en es-tu ?", "Where are you starting?"),
        tr("Quel est ton objectif ?", "What is your goal?"),
        tr("Qu’est-ce qui t’intéresse ?", "What interests you?"),
        tr("À ton rythme", "At your own pace"),
        tr("Comment t’appeler ?", "What should we call you?"),
        tr("Ton espace, ton image", "Your space, your photo")
    ] }
    private func complete() { if editing { dismiss() } else { finish() } }
    private func saveAlias(_ value: String) {
        guard profileData.isEmpty || (try? NativeLocalProfile.decode(profileData)) != nil else { return }
        // The screen explicitly allows leaving the name blank. Clearing it must also clear the
        // stored alias instead of silently keeping the previous one behind an empty field.
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            if !profileData.isEmpty { profileData = Data() }
            return
        }
        let previous = try? NativeLocalProfile.decode(profileData)
        guard let candidate = try? NativeLocalProfile.make(alias: value, focus: previous?.focus ?? ""),
              let encoded = try? JSONEncoder().encode(candidate) else { return }
        profileData = encoded
    }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @FocusState private var aliasFocused: Bool
    private var explanations: [String] { [
        tr("Les outils et contenus de ton espace s’adaptent à ton métier.", "Your workspace and content adapt to your profession."),
        tr("On ajuste le volume de la première révision à ton niveau.", "We adjust the size of the first review to your experience."),
        tr("Ton accueil mettra en avant ce qui te rapproche de ton objectif.", "Your home prioritizes what helps you reach your goal."),
        tr("Tes recommandations et ta veille donnent la priorité à ce sujet.", "Your recommendations and briefing prioritize this topic."),
        tr("Choisis un objectif de temps réaliste. Tu pourras le modifier.", "Choose a realistic time goal. You can change it later."),
        tr("Un prénom ou un pseudo suffit. Tu peux aussi ne rien indiquer.", "A first name or nickname is enough. You can also leave it blank."),
        tr("Personnalise ton profil avec une photo ou garde ton avatar par défaut.", "Make your profile yours with a photo or keep the default avatar.")
    ] }
    private func move(_ next: Int) {
        aliasFocused = false
        withAnimation(reduceMotion || appReduceMotion ? nil : .easeInOut(duration: 0.22)) { step = next }
    }
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                HStack {
                    Button { if step > 0 { move(step - 1) } else if editing { complete() } } label: {
                        Image(systemName: "chevron.left").font(.body.weight(.semibold)).frame(width: 44, height: 44)
                            .background(.white.opacity(0.09), in: Circle())
                    }
                    // On the first step of the initial setup, Back must not silently skip every
                    // remaining question: "Passer" remains the explicit skip action.
                    .disabled(step == 0 && !editing)
                    .opacity(step == 0 && !editing ? 0 : 1)
                    .accessibilityHidden(step == 0 && !editing)
                    .accessibilityLabel(tr("Retour", "Back"))
                    Spacer()
                    Text("\(step + 1) / 7").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    Spacer()
                    Button(tr("Passer", "Skip"), action: complete)
                        .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                        .accessibilityIdentifier("native-personal-setup-skip")
                }
                HStack(spacing: 5) {
                    ForEach(0..<7, id: \.self) { index in
                        Capsule().fill(index <= step ? VEKAIDTheme.accessibleAccent : Color.white.opacity(0.13))
                            .frame(height: 4)
                    }
                }.accessibilityHidden(true)
            }.padding(.horizontal, 24).padding(.bottom, 12)
             .frame(maxWidth: 540)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if step == 0 {
                            NativeEditorialPhoto(asset: NativeLearnerProfile.stored(role)?.experience(language.identifier).asset ?? "ApprovedStudent", height: 116)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .accessibilityHidden(true)
                        }
                        Text(headings[step]).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                        Text(explanations[step]).font(.body).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        questions
                    }
                    .id("personal-question-\(step)")
                    .padding(.horizontal, 24).padding(.vertical, 10)
                    .frame(maxWidth: 540).frame(maxWidth: .infinity)
                }
                .onChange(of: step) { value in proxy.scrollTo("personal-question-\(value)", anchor: .top) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                Button { if step == 6 { complete() } else { move(step + 1) } } label: {
                    Text(step == 6 ? tr("Ouvrir mon espace", "Open my space") : tr("Continuer", "Continue"))
                        .frame(maxWidth: .infinity)
                }.buttonStyle(VEKAIDActionStyle(emphasis: .primary))
                    .accessibilityIdentifier("native-personal-setup-next")
                Text(tr("Facultatif · Modifiable dans ton profil", "Optional · Editable in Profile"))
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(.horizontal, 24).padding(.vertical, 10)
             .frame(maxWidth: 540).frame(maxWidth: .infinity)
             .background(Color(red: 0.075, green: 0.08, blue: 0.095))
        }
        .foregroundStyle(VEKAIDTheme.ink)
        .background { NativeWelcomeBackdrop(animated: !reduceMotion && !appReduceMotion) }
        .preferredColorScheme(.dark)
        .navigationBarBackButtonHidden(true)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { alias = (try? NativeLocalProfile.decode(profileData))?.alias ?? "" }
    }
    @ViewBuilder private var questions: some View {
        switch step {
        case 0:
            ForEach(NativeLearnerProfile.allCases) { item in
                choice(item.name(language.identifier), icon: item.icon, selected: role == item.rawValue) { role = item.rawValue }
            }
        case 1:
            choice(tr("Je découvre", "New to it"), icon: "leaf", selected: level == "new") { level = "new" }
            choice(tr("J’ai des bases", "Some experience"), icon: "book", selected: level == "some") { level = "some" }
            choice(tr("Je pratique déjà", "Experienced"), icon: "checkmark.seal", selected: level == "experienced") { level = "experienced" }
        case 2:
            choice(tr("Apprendre", "Learn"), icon: "graduationcap", selected: objective == "learn") { objective = "learn" }
            choice(tr("Trouver un emploi", "Find a job"), icon: "briefcase", selected: objective == "job") { objective = "job" }
            choice(tr("Construire des projets", "Build projects"), icon: "hammer", selected: objective == "build") { objective = "build" }
            choice(tr("Rester à jour", "Stay informed"), icon: "newspaper", selected: objective == "watch") { objective = "watch" }
        case 3:
            choice(tr("Cybersécurité", "Cybersecurity"), icon: "shield", selected: interest == "security") { interest = "security" }
            choice("IA / AI", icon: "brain", selected: interest == "ai") { interest = "ai" }
            choice(tr("Développement", "Development"), icon: "chevron.left.forwardslash.chevron.right", selected: interest == "dev") { interest = "dev" }
            choice(tr("Systèmes & réseaux", "Systems & networks"), icon: "network", selected: interest == "systems") { interest = "systems" }
            choice(tr("Cloud & DevOps", "Cloud & DevOps"), icon: "cloud", selected: interest == "cloud") { interest = "cloud" }
            choice(tr("Données & recherche", "Data & research"), icon: "chart.bar", selected: interest == "data") { interest = "data" }
            choice(tr("Mobile & logiciels", "Mobile & software"), icon: "iphone", selected: interest == "mobile") { interest = "mobile" }
            choice(tr("Toute la tech", "All tech"), icon: "globe", selected: interest == "all") { interest = "all" }
        case 4:
            ForEach([5, 10, 15, 30], id: \.self) { time in
                choice("\(time) min", icon: "clock", selected: minutes == time) { minutes = time }
            }
        case 5:
            TextField(tr("Ton prénom ou pseudo", "Your name or nickname"), text: $alias)
                .textContentType(.nickname).focused($aliasFocused).submitLabel(.done).onSubmit { aliasFocused = false }.padding(14)
                .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 14))
                .onChange(of: alias) { saveAlias($0) }
        default:
            NativePersonalPhotoPicker(language: language)
        }
    }
    private func choice(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).frame(width: 28)
                Text(title).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(selected ? VEKAIDTheme.accessibleAccent : Color.secondary)
            }
            .padding(14).frame(minHeight: 54)
            .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(selected ? VEKAIDTheme.accessibleAccent : Color.white.opacity(0.12), lineWidth: 1.5) }
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct NativePersonalIdentity: View {
    let language: NativeShellLocale
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.avatarKey)) private var avatar = Data()
    @AppStorage(NativeAccounts.storageKey(NativeLocalProfile.storageKey)) private var data = Data()
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.goalKey)) private var goal = ""
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.interestKey)) private var interest = ""
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.levelKey)) private var level = ""
    private var name: String? { (try? NativeLocalProfile.decode(data))?.alias }
    var body: some View {
        if name != nil || !avatar.isEmpty || !goal.isEmpty || !interest.isEmpty || !level.isEmpty {
            HStack(spacing: 14) {
                NativePersonalPortrait(data: avatar, size: 54)
                VStack(alignment: .leading, spacing: 4) {
                    Text(name.map { (language.identifier == "fr" ? "Bonjour, " : "Hello, ") + $0 } ?? (language.identifier == "fr" ? "Ton espace" : "Your space"))
                        .font(.title3.weight(.semibold))
                    if !goal.isEmpty { Text(goalLabel).font(.subheadline).foregroundStyle(VEKAIDTheme.muted) }
                }
                Spacer()
            }.accessibilityElement(children: .combine)
        }
    }
    private var goalLabel: String {
        let fr = language.identifier == "fr"
        switch goal {
        case "learn": return fr ? "Apprendre" : "Learn"
        case "job": return fr ? "Préparer mon avenir professionnel" : "Prepare my career"
        case "build": return fr ? "Construire mes projets" : "Build my projects"
        case "watch": return fr ? "Rester à jour" : "Stay informed"
        default: return ""
        }
    }
}
struct NativePersonalPortrait: View {
    let data: Data
    let size: CGFloat
    var body: some View {
        Group {
            #if os(iOS)
            if let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
            }
            #else
            Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
            #endif
        }.frame(width: size, height: size).clipShape(Circle()).accessibilityHidden(true)
    }
}
struct NativePersonalPhotoPicker: View {
    let language: NativeShellLocale
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.avatarKey)) private var avatar = Data()
    #if os(iOS)
    @State private var item: PhotosPickerItem?
    @State private var failed = false
    #endif
    var body: some View {
        VStack(alignment: .center, spacing: 12) {
            NativePersonalPortrait(data: avatar, size: 100)
            #if os(iOS)
            PhotosPicker(selection: $item, matching: .images) {
                Label(language.identifier == "fr" ? "Choisir une photo" : "Choose a photo", systemImage: "photo")
            }
            .task(id: item) {
                guard let item else { return }
                guard let input = try? await item.loadTransferable(type: Data.self), !Task.isCancelled,
                      input.count <= 20_000_000,
                      let source = CGImageSourceCreateWithData(input as CFData, nil),
                      let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 512
                      ] as CFDictionary),
                      let jpeg = UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.72),
                      jpeg.count <= 512_000 else { if !Task.isCancelled { failed = true }; return }
                guard !Task.isCancelled else { return }
                avatar = jpeg
                failed = false
            }
            if failed { Text(language.identifier == "fr" ? "Impossible de lire cette photo." : "Unable to read this photo.").font(.footnote) }
            #endif
            if !avatar.isEmpty {
                Button(language.identifier == "fr" ? "Retirer la photo" : "Remove photo", role: .destructive) {
                    #if os(iOS)
                    item = nil
                    #endif
                    avatar = Data()
                }
            }
            Text(language.identifier == "fr" ? "Photo conservée sur cet appareil." : "Photo stays on this device.")
                .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
        }.frame(maxWidth: .infinity)
    }
}

