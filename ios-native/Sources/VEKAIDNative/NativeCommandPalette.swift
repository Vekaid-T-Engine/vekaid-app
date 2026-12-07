import SwiftUI

struct NativeCommandPalette: View {
    let language: NativeShellLocale
    let open: (NativeCommand) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var focused: Bool
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false

    var body: some View {
        let copy = NativeCommandCopy(language)
        let results = NativeCommand.results(query, language: language)
            .filter { NativeInternalSpace.isVisible($0, internalSpace: internalSpace) }
        NavigationStack {
            VEKAIDSignatureList {
                TextField(copy.title, text: $query)
                    .focused($focused)
                    .submitLabel(.go)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit { if let first = results.first { open(first) } }
                    .accessibilityIdentifier("native-command-query")
                if results.isEmpty {
                    Text(copy.empty).foregroundStyle(.secondary)
                }
                ForEach(results) { command in
                    Button { open(command) } label: {
                        Label(command.title(language), systemImage: command.symbol)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("native-command-" + command.rawValue)
                }
            }
            .navigationTitle(copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(copy.close) { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
            }
            .onAppear { focused = true }
        }
        .nativeShellLocale(language)
    }
}
