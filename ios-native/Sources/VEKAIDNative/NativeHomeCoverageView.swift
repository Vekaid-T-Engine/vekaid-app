import SwiftUI

struct NativeHomeCoverageView: View {
    private struct Observations: Sendable {
        let windows: NativeHomeCoverage.Source
        let availability: NativeHomeCoverage.Source
    }

    let language: NativeShellLocale
    let githubImported: Bool
    let active: Bool
    let openChecks: () -> Void
    @Environment(\.scenePhase) private var phase
    @State private var local: Observations?

    private var canRead: Bool { active && phase == .active }

    var body: some View {
        VEKAIDPanel(.quiet) {
            VStack(alignment: .leading, spacing: 9) {
                Text(copy(.title)).font(.headline).accessibilityAddTraits(.isHeader)
                if let local {
                    let coverage = NativeHomeCoverage(windows: local.windows, availability: local.availability,
                                                      github: githubImported ? .present : .missing)
                    LabeledContent(copy(.tally)) {
                        Text(verbatim: fraction(coverage.observed)).monospacedDigit()
                    }.accessibilityIdentifier("native-home-observed-sources")
                    if coverage.incomplete { Text(copy(.incomplete)).foregroundStyle(VEKAIDTheme.muted) }
                } else {
                    ProgressView().accessibilityLabel(Text(copy(.tally)))
                }
                Text(copy(.scope)).font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                Button(copy(.check), action: openChecks)
                    .buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                    .accessibilityIdentifier("native-home-open-checks")
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .task(id: canRead) {
            guard canRead else { return }
            local = nil
            let observed = await Task.detached(priority: .utility) {
                Observations(
                    windows: NativeHomeCoverage.local { try NativeLocalLiveReportStore.appStore().load() },
                    availability: NativeHomeCoverage.local(
                        { try NativeManualAvailabilityStore.local().read() },
                        reportsObservation: { $0.observations.contains { $0.state != .unknown } }
                    )
                )
            }.value
            guard !Task.isCancelled else { return }
            local = observed
        }
    }

    private func copy(_ key: NativeHomeCoverage.Copy) -> String {
        NativeHomeCoverage.text(key, language.identifier)
    }

    private func fraction(_ count: Int) -> String {
        let numerator = count.formatted(.number.locale(language.locale))
        let maximum = 3.formatted(.number.locale(language.locale))
        return "\u{2066}" + numerator + "/" + maximum + "\u{2069}"
    }
}
