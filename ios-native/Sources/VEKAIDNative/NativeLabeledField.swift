import SwiftUI

/// A form text field whose label stays visible while the user types.
///
/// HIG (Text fields): a placeholder disappears on input and does not replace a label. While the
/// field is empty the label is its placeholder, exactly as before; once text is entered the same
/// label shows as a caption above, so it is never lost. The caption's space is always reserved,
/// so typing does not shift the form, and it is hidden from VoiceOver, which already reads the
/// field's label.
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
                .opacity(text.isEmpty ? 0 : 1)
                .accessibilityHidden(true)
            TextField(label, text: $text, axis: axis)
                .lineLimit(lines)
        }
    }
}
