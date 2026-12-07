import SwiftUI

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
        VEKAIDSignatureForm {
            VEKAIDSection(language.text(.missions)) {
                TextField(language.text(.missionTitle), text: $title)
                    .accessibilityLabel(Text(language.text(.missionTitle)))
                    .accessibilityIdentifier("native-mission-editor-title")
                if !creating {
                    Toggle(language.text(.completedStatus), isOn: $completed)
                }
            }
            VEKAIDSection(copy.text(.context)) {
                notes(copy.text(.contextPrompt), $context)
            }
            VEKAIDSection(copy.text(.outcome)) {
                TextField(copy.text(.outcomePrompt), text: $outcome, axis: .vertical)
                    .accessibilityLabel(Text(copy.text(.outcomePrompt)))
                    .accessibilityIdentifier("native-mission-outcome")
                    .lineLimit(2...5)
            }
            VEKAIDSection(copy.text(.verification)) {
                notes(copy.text(.constraints), $constraints)
                notes(copy.text(.acceptance), $acceptance)
                notes(copy.text(.tests), $tests)
            }
            VEKAIDSection(copy.text(.evidence)) {
                TextField(copy.text(.evidencePrompt), text: $evidence, axis: .vertical)
                    .accessibilityLabel(Text(copy.text(.evidencePrompt)))
                    .lineLimit(2...5)
                Text(copy.text(.linkPolicy))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if updated == nil {
                Text(copy.text(.limits))
                    .foregroundStyle(.secondary)
            }
            if failed {
                Text(copy.text(.saveFailure))
            }
        }
        .navigationTitle(creating ? language.text(.newMission) : copy.text(.details))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(copy.text(.save)) {
                    guard let updated else { return }
                    if write(updated) { dismiss() } else { failed = true }
                }.disabled(updated == nil || (!creating && updated == mission))
            }
        }
    }
    private func notes(_ label: String, _ value: Binding<String>) -> some View {
        TextField(label, text: value, axis: .vertical)
            .accessibilityLabel(Text(label))
            .lineLimit(2...5)
    }
}
