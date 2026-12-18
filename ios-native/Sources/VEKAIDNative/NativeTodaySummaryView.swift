import SwiftUI

struct NativeTodaySummaryView: View {
    let language: NativeShellLocale
    let missions: NativeTodaySummary.Missions
    let onMissions: (NativeMissionFilter) -> Void
    @Environment(\.scenePhase) private var phase
    @State private var evidence = NativeTodaySummary.Value.loading

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NativeTodaySummary.text(.title, language.identifier))
                .font(.headline)
                .padding(.bottom, 5)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("native-today-local-summary")
            if case .count(let active) = missions.active,
               case .count(let completed) = missions.completed,
               active + completed > 0 {
                ProgressView(value: Double(completed), total: Double(active + completed))
                    .tint(VEKAIDTheme.progress)
                    .accessibilityLabel(Text(language.text(.completedStatus)))
                    .accessibilityValue(Text(verbatim: "\(completed.formatted(.number.locale(language.locale))) / \((active + completed).formatted(.number.locale(language.locale)))"))
                    .padding(.vertical, 8)
            }
            Button {
                onMissions(.active)
            } label: {
                row(language.text(.activeMissions), "circle.dotted", missions.active)
            }.accessibilityIdentifier("native-today-active")
            Divider()
            Button {
                onMissions(.done)
            } label: {
                row(language.text(.completedStatus), "checkmark.circle", missions.completed)
            }.accessibilityIdentifier("native-today-completed")
            Divider()
            NavigationLink {
                NativeSkillEvidenceView(language: language)
            } label: {
                row(NativeTodaySummary.text(.evidence, language.identifier), "medal", evidence)
            }.accessibilityIdentifier("native-today-evidence")
        }
        .buttonStyle(.plain)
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

    private func row(_ title: String, _ symbol: String, _ value: NativeTodaySummary.Value) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(VEKAIDTheme.muted)
                .accessibilityHidden(true)
            Text(title).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Group {
                switch value {
                case .count(let number):
                    Text(verbatim: number.formatted(.number.locale(language.locale)))
                        .font(.title2.weight(.semibold).monospacedDigit()).foregroundStyle(VEKAIDTheme.ink)
                case .loading:
                    ProgressView().accessibilityLabel(Text(title))
                case .unavailable:
                    Text(language.text(.storageUnavailable))
                        .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                }
            }
            Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                .accessibilityHidden(true)
        }
        .frame(minHeight: 48)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
