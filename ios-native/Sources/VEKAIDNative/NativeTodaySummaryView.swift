import SwiftUI

/// A snapshot, not an invented chart history. Both marks drill into the existing local Work
/// filter; the actual text and counts are readable without colour or a chart gesture.
struct NativeTodaySummaryView: View {
    let language: NativeShellLocale
    let missions: NativeTodaySummary.Missions
    let onMissions: (NativeMissionFilter) -> Void
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.vekaidLargerTouchTargets) private var enlarged
    @ScaledMetric(relativeTo: .largeTitle) private var totalSize: CGFloat = 48
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var entered = false
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }

    private var contrast: Bool { systemContrast == .increased || appContrast }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(NativeTodaySummary.text(.title, language.identifier))
                .font(.subheadline)
                .foregroundStyle(VEKAIDTheme.muted)
                .accessibilityIdentifier("native-today-local-summary")
            if let breakdown = missions.breakdown {
                let countLayout = type.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 9))
                countLayout {
                    if !type.isAccessibilitySize && breakdown.total > 0 {
                        ZStack {
                            Circle().strokeBorder(VEKAIDTheme.metallicHighlight.opacity(contrast ? 1 : 0.25), lineWidth: 7)
                            Circle().trim(from: 0, to: CGFloat(reduceMotion || entered ? breakdown.completedFraction : 0))
                                .stroke(VEKAIDTheme.accessibleAccent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.82), value: breakdown.completedFraction)
                            Image(systemName: "checkmark").font(.title3.weight(.semibold))
                                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                        }
                        .frame(width: 54, height: 54)
                        .accessibilityHidden(true)
                    }
                    animatedNumber(breakdown.total)
                        .font(.system(size: totalSize, weight: .light, design: .default).monospacedDigit())
                        .foregroundStyle(VEKAIDTheme.ink)
                        .accessibilityLabel(Text(language.text(.missions)))
                        .accessibilityValue(Text(verbatim: number(breakdown.total)))
                        .accessibilityIdentifier("native-home-value")
                    Text(language.text(.missions))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(VEKAIDTheme.muted)
                        .accessibilityHidden(true)
                }
                .fixedSize(horizontal: false, vertical: true)

                let layout = type.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                layout {
                    metric(language.text(.activeStatus), count: breakdown.active,
                           fraction: breakdown.activeFraction, filter: .active,
                           identifier: "native-today-active", highlighted: true)
                    metric(language.text(.completedStatus), count: breakdown.completed,
                           fraction: breakdown.completedFraction, filter: .done,
                           identifier: "native-today-completed", highlighted: false)
                }
            } else if missions.active == .loading {
                ProgressView(language.text(.loadingMissions))
                    .foregroundStyle(VEKAIDTheme.muted)
            } else {
                Label(language.text(.storageUnavailable), systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(VEKAIDTheme.muted)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VEKAIDTheme.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.82)) { entered = true }
        }
        .onDisappear { entered = false }
    }

    @ViewBuilder private func animatedNumber(_ value: Int) -> some View {
        if #available(iOS 17.0, *), !reduceMotion {
            Text(verbatim: number(value))
                .contentTransition(.numericText())
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: value)
        } else {
            Text(verbatim: number(value))
        }
    }

    private func number(_ value: Int) -> String {
        value.formatted(.number.locale(language.locale))
    }

    private func metric(_ title: String, count: Int, fraction: Double, filter: NativeMissionFilter,
                        identifier: String, highlighted: Bool) -> some View {
        Button { onMissions(filter) } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(title).font(.footnote.weight(.medium))
                        .foregroundStyle(VEKAIDTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.forward")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(VEKAIDTheme.muted)
                        .accessibilityHidden(true)
                }
                animatedNumber(count)
                    .font(.title2.weight(.medium).monospacedDigit())
                    .foregroundStyle(VEKAIDTheme.ink)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().strokeBorder(VEKAIDTheme.metallicHighlight.opacity(contrast ? 1 : 0.5),
                                               lineWidth: 1)
                        if fraction > 0 {
                            // Rounded terminals echo the V mark's round stroke caps. Length is
                            // exactly proportional to the actual count; zero is an empty track.
                            Capsule()
                                .fill(contrast ? VEKAIDTheme.ink :
                                        (highlighted ? VEKAIDTheme.accent : VEKAIDTheme.metallicHighlight))
                                .frame(width: proxy.size.width * CGFloat(reduceMotion || entered ? fraction : 0))
                                .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.82), value: fraction)
                        }
                    }
                }
                .frame(height: 10)
                .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: NativeTouchTargets.minimum(48, enlarged: enlarged), alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(NativeEditorialPressStyle())
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: number(count)))
        .accessibilityIdentifier(identifier)
    }
}

/// Keep evidence visible and linked to its existing screen, without stealing the dashboard's
/// primary focus or sharing a mutable data source across account spaces.
struct NativeTodayEvidenceRow: View {
    let language: NativeShellLocale
    var inList = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.vekaidLargerTouchTargets) private var enlarged
    @State private var evidence = NativeTodaySummary.Value.loading

    var body: some View {
        let title = NativeTodaySummary.text(.evidence, language.identifier)
        NavigationLink {
            NativeSkillEvidenceView(language: language)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "medal").foregroundStyle(VEKAIDTheme.muted)
                    .accessibilityHidden(true)
                Text(title).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                switch evidence {
                case .count(let count):
                    Text(verbatim: count.formatted(.number.locale(language.locale)))
                        .font(.title2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(VEKAIDTheme.ink)
                case .loading:
                    ProgressView().accessibilityLabel(Text(title))
                case .unavailable:
                    Text(language.text(.storageUnavailable))
                        .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                }
                if !inList {
                    Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: NativeTouchTargets.minimum(48, enlarged: enlarged))
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("native-today-evidence")
        .task(id: phase) {
            guard phase == .active else { return }
            evidence = .loading
            let count = await Task.detached(priority: .utility) {
                do { return NativeTodaySummary.Value.count(try NativeEvidenceStore.appStore().load().count) }
                catch { return .unavailable }
            }.value
            guard !Task.isCancelled else { return }
            evidence = count
        }
    }
}
