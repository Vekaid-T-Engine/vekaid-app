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
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(id)
    }
}



// Account-scoped, optional setup. Every selection is persisted immediately; Skip never erases it.
struct NativePersonalSetup: View {
    /// Seven persisted questions: role, level, goal, interest, pace, name and photo.
    static let stepCount = 7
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
    @Environment(\.vekaidLargerTouchTargets) private var largerTouchTargets

    private func copy(_ key: NativePersonalSetupCopy.Key) -> String {
        NativePersonalSetupCopy.text(key, language.identifier)
    }

    private var headings: [String] { [
        copy(.roleTitle), copy(.levelTitle), copy(.goalTitle), copy(.interestTitle),
        copy(.paceTitle), copy(.nameTitle), copy(.photoTitle)
    ] }
    private func complete() { if editing { dismiss() } else { finish() } }
    private func saveAlias(_ value: String) {
        guard let next = try? NativeLocalProfile.updatingAlias(value, in: profileData),
              next != profileData else { return }
        profileData = next
    }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @FocusState private var aliasFocused: Bool
    private var explanations: [String] { [
        copy(.roleBody), copy(.levelBody), copy(.goalBody), copy(.interestBody),
        copy(.paceBody), copy(.nameBody), copy(.photoBody)
    ] }
    private func move(_ next: Int) {
        aliasFocused = false
        withAnimation(reduceMotion || appReduceMotion ? nil : .easeInOut(duration: 0.22)) { step = next }
    }
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                HStack(alignment: .center, spacing: 8) {
                    let target = NativeTouchTargets.minimum(44, enlarged: largerTouchTargets)
                    Button { if step > 0 { move(step - 1) } else if editing { complete() } } label: {
                        Image(systemName: "chevron.backward").font(.body.weight(.semibold)).frame(width: target, height: target)
                            .background(.white.opacity(0.09), in: Circle())
                    }
                    // On the first step of the initial setup, Back must not silently skip every
                    // remaining question: "Passer" remains the explicit skip action. In edit mode
                    // step 1 Back returns to the caller instead of restarting the initial setup.
                    .disabled(step == 0 && !editing)
                    .opacity(step == 0 && !editing ? 0 : 1)
                    .accessibilityHidden(step == 0 && !editing)
                    .accessibilityLabel(Text(NativeOnboarding.text(.back, locale: language.identifier)))
                    .accessibilityIdentifier("native-personal-setup-back")
                    Spacer(minLength: 4)
                    Text(verbatim: NativeLocalizedCount.isolated(step + 1, locale: language.locale) + " / "
                        + NativeLocalizedCount.isolated(Self.stepCount, locale: language.locale))
                        .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Button(NativeOnboarding.text(.skip, locale: language.identifier), action: complete)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: target)
                        .accessibilityIdentifier("native-personal-setup-skip")
                }
                HStack(spacing: 5) {
                    ForEach(0..<Self.stepCount, id: \.self) { index in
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
                        Text(headings[step]).font(.largeTitle.bold())
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("native-personal-setup-title")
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
                Button { if step == Self.stepCount - 1 { complete() } else { move(step + 1) } } label: {
                    Text(copy(step == 6 ? .openSpaceAction : .continueAction))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }.buttonStyle(VEKAIDActionStyle(emphasis: .primary))
                    .accessibilityIdentifier("native-personal-setup-next")
                Text(copy(.optionalNote))
                    .font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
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
            choice(copy(.levelNew), icon: "leaf", selected: level == "new") { level = "new" }
            choice(copy(.levelSome), icon: "book", selected: level == "some") { level = "some" }
            choice(copy(.levelExperienced), icon: "checkmark.seal", selected: level == "experienced") { level = "experienced" }
        case 2:
            choice(copy(.goalLearn), icon: "graduationcap", selected: objective == "learn") { objective = "learn" }
            choice(copy(.goalJob), icon: "briefcase", selected: objective == "job") { objective = "job" }
            choice(copy(.goalBuild), icon: "hammer", selected: objective == "build") { objective = "build" }
            choice(copy(.goalWatch), icon: "newspaper", selected: objective == "watch") { objective = "watch" }
        case 3:
            choice(copy(.interestSecurity), icon: "shield", selected: interest == "security") { interest = "security" }
            choice(copy(.interestAI), icon: "brain", selected: interest == "ai") { interest = "ai" }
            choice(copy(.interestDev), icon: "chevron.left.forwardslash.chevron.right", selected: interest == "dev") { interest = "dev" }
            choice(copy(.interestSystems), icon: "network", selected: interest == "systems") { interest = "systems" }
            choice(copy(.interestCloud), icon: "cloud", selected: interest == "cloud") { interest = "cloud" }
            choice(copy(.interestData), icon: "chart.bar", selected: interest == "data") { interest = "data" }
            choice(copy(.interestMobile), icon: "iphone", selected: interest == "mobile") { interest = "mobile" }
            choice(copy(.interestAll), icon: "globe", selected: interest == "all") { interest = "all" }
        case 4:
            ForEach([5, 10, 15, 30], id: \.self) { time in
                choice(NativePersonalSetupCopy.minutes(time, language.identifier), icon: "clock", selected: minutes == time) { minutes = time }
            }
        case 5:
            TextField(copy(.aliasPlaceholder), text: $alias)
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
                Image(systemName: icon).frame(width: 28).accessibilityHidden(true)
                Text(title).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? VEKAIDTheme.accessibleAccent : Color.secondary)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .frame(minHeight: NativeTouchTargets.minimum(54, enlarged: largerTouchTargets))
            .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(selected ? VEKAIDTheme.accessibleAccent : Color.white.opacity(0.12), lineWidth: 1.5) }
            .contentShape(RoundedRectangle(cornerRadius: 16))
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
    private var name: String? {
        guard let value = try? NativeLocalProfile.decode(data), !value.alias.isEmpty else { return nil }
        return value.alias
    }
    private func copy(_ key: NativePersonalSetupCopy.Key) -> String {
        NativePersonalSetupCopy.text(key, language.identifier)
    }
    var body: some View {
        if name != nil || !avatar.isEmpty || !goal.isEmpty || !interest.isEmpty || !level.isEmpty {
            HStack(spacing: 14) {
                NativePersonalPortrait(data: avatar, size: 54)
                VStack(alignment: .leading, spacing: 4) {
                    Text(name.map { NativePersonalSetupCopy.greeting($0, language.identifier) } ?? copy(.yourSpace))
                        .font(.title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    if !goal.isEmpty { Text(goalLabel).font(.subheadline).foregroundStyle(VEKAIDTheme.muted) }
                }
                Spacer(minLength: 0)
            }.accessibilityElement(children: .combine)
        }
    }
    private var goalLabel: String {
        switch goal {
        case "learn": return copy(.goalLearn)
        case "job": return copy(.goalJob)
        case "build": return copy(.goalBuild)
        case "watch": return copy(.goalWatch)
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
    @Environment(\.vekaidLargerTouchTargets) private var largerTouchTargets
    #if os(iOS)
    @State private var item: PhotosPickerItem?
    @State private var failed = false
    #endif
    private func copy(_ key: NativePersonalSetupCopy.Key) -> String {
        NativePersonalSetupCopy.text(key, language.identifier)
    }
    var body: some View {
        VStack(alignment: .center, spacing: 12) {
            NativePersonalPortrait(data: avatar, size: 100)
            #if os(iOS)
            PhotosPicker(selection: $item, matching: .images) {
                Label(copy(.choosePhoto), systemImage: "photo")
                    .frame(minHeight: NativeTouchTargets.minimum(44, enlarged: largerTouchTargets))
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
            if failed {
                Text(copy(.photoFailed)).font(.footnote)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            #endif
            if !avatar.isEmpty {
                Button(copy(.removePhoto), role: .destructive) {
                    #if os(iOS)
                    item = nil
                    #endif
                    avatar = Data()
                }
                .frame(minHeight: NativeTouchTargets.minimum(44, enlarged: largerTouchTargets))
            }
            Text(copy(.photoLocal))
                .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity)
    }
}

