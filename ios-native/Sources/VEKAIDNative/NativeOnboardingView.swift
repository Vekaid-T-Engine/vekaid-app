import SwiftUI

struct NativeOnboardingView: View {
    let language: NativeShellLocale
    let finish: (NativeOnboarding.Goal?) -> Void

    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var choosingGoal = false

    private func showGoals(_ value: Bool) {
        withAnimation(systemReduceMotion || appReduceMotion ? nil : .easeInOut(duration: 0.28)) {
            choosingGoal = value
        }
    }
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false

    private func copy(_ key: NativeOnboarding.TextKey) -> String {
        NativeOnboarding.text(key, locale: language.identifier)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VEKAIDTheme.sectionGap) {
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
                if choosingGoal {
                    goalPicker.transition(.opacity)
                } else {
                    welcome.transition(.opacity)
                }
            }
            .padding(VEKAIDTheme.pageInset)
            .padding(.vertical, 16)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background { VEKAIDAtmosphere() }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: VEKAIDTheme.sectionGap) {
            heading(.headline, id: "native-onboarding-welcome")
            Text(copy(.description))
                .font(.title3)
                .foregroundStyle(VEKAIDTheme.muted)
            VEKAIDPanel {
                VStack(alignment: .leading, spacing: 12) {
                    benefit(.skills)
                    benefit(.projects)
                    benefit(.computer)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(spacing: 10) {
                Button(copy(.choose)) { showGoals(true) }
                    .buttonStyle(VEKAIDActionStyle(emphasis: .primary))
                    .accessibilityIdentifier("native-onboarding-choose")
                Button(copy(.explore)) { finish(nil) }
                    .buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                    .accessibilityIdentifier("native-onboarding-explore")
            }
        }
    }

    private var goalPicker: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { showGoals(false) } label: {
                Label(copy(.back), systemImage: "chevron.backward")
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("native-onboarding-back")
            heading(.question, id: "native-onboarding-goal-question")
            Text(copy(.optional)).foregroundStyle(VEKAIDTheme.muted)
            Button(copy(.skip)) { finish(nil) }
                .buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                .accessibilityIdentifier("native-onboarding-skip")
            VEKAIDPanel {
                VStack(spacing: 0) {
                    ForEach(NativeInternalSpace.onboardingGoals(internalSpace: internalSpace), id: \.self) { goal in
                        if goal != .skills { Divider() }
                        Button { finish(goal) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                benefit(goal)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.forward")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(VEKAIDTheme.muted)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 48)
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native-onboarding-goal-\(goal.rawValue)")
                    }
                }
            }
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
