import SwiftUI

/// A form text field whose label stays visible while the user types.
///
/// HIG (Text fields): a placeholder disappears on input and does not replace a label. The label
/// stays the field's accessibility label, so VoiceOver and UI tests still find it by name, and the
/// visible caption is hidden from VoiceOver to avoid reading it twice.
struct NativeLabeledField: View {
    let label: String
    @Binding var text: String
    var axis: Axis = .horizontal
    var lines: ClosedRange<Int> = 1...1

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text(verbatim: ""), axis: axis)
                .lineLimit(lines)
        }
    }
}
