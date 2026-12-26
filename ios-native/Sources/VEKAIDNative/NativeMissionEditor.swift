import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct NativeMissionEditor: View {
    @Environment(\.dismiss) private var dismiss
    let mission: Mission
    let creating: Bool
    let language: NativeShellLocale
    private var copy: NativeMissionEditorCopy { NativeMissionEditorCopy(language) }
    let write: (Mission) -> Bool
    @State private var title: String
    @State private var outcome: String
    @State private var evidence: String
    @State private var completed: Bool
    @State private var context: String
    @State private var constraints: String
    @State private var acceptance: String
    @State private var tests: String
    @State private var failed = false
    @State private var verificationExpanded = false
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    @FocusState private var titleFocused: Bool

    init(mission: Mission, language: NativeShellLocale, creating: Bool = false, write: @escaping (Mission) -> Bool) {
        self.mission = mission
        self.creating = creating
        self.language = language
        self.write = write
        _title = State(initialValue: mission.title)
        _outcome = State(initialValue: mission.outcome ?? "")
        _evidence = State(initialValue: mission.evidence ?? "")
        _completed = State(initialValue: mission.completed)
        _context = State(initialValue: mission.context ?? "")
        _constraints = State(initialValue: mission.constraints ?? "")
        _acceptance = State(initialValue: mission.acceptance ?? "")
        _tests = State(initialValue: mission.tests ?? "")
    }

    private var updated: Mission? {
        NativeMissionChanges.edit(mission, title: title, outcome: outcome,
                                  evidence: evidence, completed: completed, context: context,
                                  constraints: constraints, acceptance: acceptance, tests: tests)
    }

    var body: some View {
        NativeProductCanvas {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: creating ? "square.and.pencil" : (completed ? "checkmark.circle.fill" : "scope"))
                        .font(.title.weight(.medium))
                        .foregroundStyle(VEKAIDTheme.accessibleAccent)
                        .frame(width: 48, height: 48)
                        .background(VEKAIDTheme.surfaceRaised, in: Circle())
                        .accessibilityHidden(true)
                    Text(creating ? language.text(.newMission) : copy.text(.details))
                        .font(.largeTitle.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                Text(language.text(.missionTitle))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VEKAIDTheme.muted)
                    .accessibilityHidden(true)
                TextField(language.text(.missionTitle), text: $title)
                    .font(.title3.weight(.semibold))
                    .focused($titleFocused)
                    .submitLabel(.done)
                    .onSubmit { titleFocused = false }
                    .accessibilityLabel(Text(language.text(.missionTitle)))
                    .accessibilityIdentifier("native-mission-editor-title")
                    .padding(14)
                    .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 14))
                if !title.isEmpty && NativeMissionChanges.title(title) == nil {
                    limitNotice(id: "title")
                }
                if !creating {
                    Toggle(language.text(.completedStatus), isOn: $completed)
                }
            }
            NativeUXPanel(title: copy.text(.context), icon: "text.alignleft", concentricFields: true) {
                notes(copy.text(.contextPrompt), $context)
            }
            NativeUXPanel(title: copy.text(.outcome), icon: "target", concentricFields: true) {
                TextField(copy.text(.outcomePrompt), text: $outcome, axis: .vertical)
                    .accessibilityLabel(Text(copy.text(.outcomePrompt)))
                    .accessibilityIdentifier("native-mission-outcome")
                    .lineLimit(2...5)
                    .padding(12)
                    .vekaidConcentricSurface(VEKAIDTheme.surfaceRaised, fallbackRadius: 12)
                if outcome.utf16.count > NativeMissionChanges.maxNote { limitNotice(id: "outcome") }
            }
            if creating {
                NativeUXPanel(title: copy.text(.verification), icon: "checklist", concentricFields: true) {
                    DisclosureGroup(isExpanded: $verificationExpanded) {
                        verificationFields
                    } label: {
                        Text(copy.text(.verification))
                    }
                    .accessibilityIdentifier("native-mission-verification")
                    if !verificationExpanded && [constraints, acceptance, tests].contains(where: {
                        $0.utf16.count > NativeMissionChanges.maxNote
                    }) {
                        limitNotice(id: "verification")
                    }
                }
            } else {
                NativeUXPanel(title: copy.text(.verification), icon: "checklist", concentricFields: true) {
                    verificationFields
                }
            }
            NativeUXPanel(title: copy.text(.evidence), icon: "doc.badge.checkmark", concentricFields: true) {
                TextField(copy.text(.evidencePrompt), text: $evidence, axis: .vertical)
                    .accessibilityLabel(Text(copy.text(.evidencePrompt)))
                    .lineLimit(2...5)
                    .padding(12)
                    .vekaidConcentricSurface(VEKAIDTheme.surfaceRaised, fallbackRadius: 12)
                if evidence.utf16.count > NativeMissionChanges.maxNote { limitNotice(id: "evidence") }
                Text(copy.text(.linkPolicy))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if failed {
                Text(copy.text(.saveFailure))
            }
        }
        .onChange(of: updated) { _ in failed = false }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: verificationExpanded)
        .navigationTitle(creating ? language.text(.newMission) : copy.text(.details))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(copy.text(.save)) {
                    guard let updated else { return }
                    if write(updated) {
                        #if canImport(UIKit)
                        if !creating { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                        #endif
                        dismiss()
                    } else { failed = true }
                }.disabled(updated == nil || (!creating && updated == mission))
            }
        }
    }
    @ViewBuilder private var verificationFields: some View {
        notes(copy.text(.constraints), $constraints, id: "constraints")
        notes(copy.text(.acceptance), $acceptance, id: "acceptance")
        notes(copy.text(.tests), $tests, id: "tests")
    }

    private func notes(_ label: String, _ value: Binding<String>, id: String = "context") -> some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField(label, text: value, axis: .vertical)
                .accessibilityLabel(Text(label))
                .lineLimit(2...5)
                .padding(12)
                .vekaidConcentricSurface(VEKAIDTheme.surfaceRaised, fallbackRadius: 12)
            if value.wrappedValue.utf16.count > NativeMissionChanges.maxNote {
                limitNotice(id: id)
            }
        }
    }

    private func limitNotice(id: String) -> some View {
        Text(copy.text(.limits))
            .font(.footnote)
            .foregroundStyle(VEKAIDTheme.ink)
            .accessibilityIdentifier("native-mission-limit-" + id)
    }
}

