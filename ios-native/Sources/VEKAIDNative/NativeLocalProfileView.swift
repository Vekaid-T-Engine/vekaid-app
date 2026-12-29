import SwiftUI

struct NativeLocalProfileView: View {
    let language: NativeShellLocale

    private func copy(_ key: NativeProfileCopy.Key) -> String {
        NativeProfileCopy.text(key, language.identifier)
    }

    @AppStorage private var data: Data

    init(language: NativeShellLocale) {
        self.language = language
        _data = AppStorage(wrappedValue: Data(), NativeAccounts.storageKey(NativeLocalProfile.storageKey))
    }
    @State private var alias = ""
    @State private var focus = ""
    @State private var loaded = false
    @State private var blocked = false
    @State private var saved = false
    @State private var confirmDelete = false

    private var candidate: NativeLocalProfile? { try? NativeLocalProfile.make(alias: alias, focus: focus) }

    var body: some View {
        VEKAIDSignatureForm {
            VEKAIDSection(copy(.title)) {
                NativePersonalPhotoPicker(language: language)
                Text(copy(.localOnly))
                    .foregroundStyle(.secondary)
                TextField(copy(.name), text: $alias).disabled(blocked)
                    .accessibilityIdentifier("native-profile-display-name")
                TextField(copy(.goal), text: $focus).disabled(blocked)
                    .accessibilityIdentifier("native-profile-work-goal")
                if blocked {
                    Text(copy(.unreadable))
                } else {
                    Button(copy(.save)) {
                        guard let candidate,
                              let encoded = try? JSONEncoder().encode(candidate) else { return }
                        data = encoded
                        saved = true
                    }.disabled(!loaded || candidate == nil)
                    if saved {
                        Text(copy(.saved))
                            .foregroundStyle(VEKAIDTheme.ink)
                            .accessibilityIdentifier("native-profile-saved")
                    }
                }
            }
            if !data.isEmpty {
                Section {
                    Button(copy(.remove), role: .destructive) { confirmDelete = true }
                }
            }
        }
        .onChange(of: alias) { _ in saved = false }
        .onChange(of: focus) { _ in saved = false }
        .navigationTitle(copy(.title))
        .confirmationDialog(copy(.confirmRemoval), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(copy(.confirm), role: .destructive) {
                alias = ""
                focus = ""
                data = Data()
                blocked = false
                saved = false
            }
        }
        .task {
            guard !loaded else { return }
            defer { loaded = true }
            guard !data.isEmpty else { return }
            do {
                let profile = try NativeLocalProfile.decode(data)
                alias = profile.alias; focus = profile.focus
            } catch { blocked = true }
        }
    }
}
