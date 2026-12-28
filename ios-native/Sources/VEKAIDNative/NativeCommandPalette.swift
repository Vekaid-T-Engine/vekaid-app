import SwiftUI

struct NativeCommandPalette: View {
    let language: NativeShellLocale
    let open: (NativeCommand) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var query = ""
    @FocusState private var focused: Bool
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false

    var body: some View {
        let copy = NativeCommandCopy(language)
        let results = NativeCommand.results(query, language: language)
            .filter { NativeInternalSpace.isVisible($0, internalSpace: internalSpace) }
        NavigationStack {
            List {
                TextField(copy.title, text: $query)
                    .focused($focused)
                    .submitLabel(.go)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit { if let first = results.first { open(first) } }
                    .accessibilityIdentifier("native-command-query")
                    .listRowBackground(rowBackground)
                if results.isEmpty {
                    Text(copy.empty).foregroundStyle(.secondary)
                        .listRowBackground(rowBackground)
                }
                ForEach(results) { command in
                    Button { open(command) } label: {
                        Label(command.title(language), systemImage: command.symbol)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("native-command-" + command.rawValue)
                    .listRowBackground(rowBackground)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background {
                if #unavailable(iOS 16.4) {
                    VEKAIDTheme.floating.ignoresSafeArea()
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
        .modifier(CommandPalettePresentation(opaque: reduceTransparency || systemContrast == .increased || appContrast))
    }

    private var rowBackground: Color {
        // Rows sit on the floating window: a faint lift of it, never a new colour.
        (reduceTransparency || systemContrast == .increased || appContrast)
            ? VEKAIDTheme.Elevation.primary.color : Color.white.opacity(0.05)
    }
}

private struct CommandPalettePresentation: ViewModifier {
    let opaque: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content.presentationBackground {
                // Global search is a floating window: the top elevation, over the system material.
                if opaque {
                    VEKAIDTheme.floating
                } else {
                    Rectangle()
                        .fill(.regularMaterial)
                        .overlay(VEKAIDTheme.floating.opacity(0.72))
                }
            }
        } else {
            content
        }
    }
}
