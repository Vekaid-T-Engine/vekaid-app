import SwiftUI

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

