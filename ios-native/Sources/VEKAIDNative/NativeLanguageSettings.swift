import SwiftUI

struct NativeLanguageSettings: View {
    @Binding var selection: String
    let language: NativeShellLocale

    var body: some View {
        Section {
            Picker(language.text(.language), selection: $selection) {
                Text(language.text(.systemLanguage)).tag("")
                ForEach(NativeShellLocale.supported, id: \.self) { code in
                    Text(NativeShellLocale.name(code)).tag(code)
                }
            }
            .accessibilityIdentifier("native-shell-language-picker")
        } header: {
            Text(language.text(.language))
        } footer: {
            Text(language.text(.languageCoverage))
        }
    }
}

extension View {
    func nativeShellLocale(_ language: NativeShellLocale) -> some View {
        environment(\.locale, language.locale)
            .environment(\.layoutDirection, language.isRightToLeft ? .rightToLeft : .leftToRight)
    }
}
