# Native shell locale integration

Baseline eeb9032. The app and Academy share the previously deployed AppStorage preference,
`vekaid.native.academy.locale.v1`; existing explicit choices are reused. The empty
choice follows the iPhone's preferred locale when supported, otherwise French; unsupported
Traditional Chinese does not silently become Simplified Chinese. Arabic uses actual SwiftUI
right-to-left layout and native locale-aware mission counts.

## Integrate in the root container

```swift
@Environment(\.locale) private var systemLocale
@AppStorage(NativeShellLocale.preferenceKey) private var preferredLanguage = ""

private var language: NativeShellLocale {
    .resolve(preferredLanguage, systemIdentifier: systemLocale.identifier)
}
```

- Apply `.nativeShellLocale(language)` to the root TabView; do not key the view's identity to
  the language or clear its navigation/missions.
- In the settings list add `NativeLanguageSettings(selection: $preferredLanguage, language: language)`.
- Replace tab labels with `Label(language.text(.home), systemImage: "house")` and the
  equivalent `.work`, `.academy`, `.intel`, `.you`. Use the same keys in navigation titles
  where they represent those sections.
- Replace Home's heading, Quick access labels, links, loading, failure and mission count
  with the matching keys, `language.activeMissionCount(openMissions)` for the count.
  Use `String` instead of `LocalizedStringKey` in the quick-destination helper.
- Localize the settings accessibility and migration text with the supplied keys.
  Do not auto-translate user data, original source articles or hard-code provider names as translated content.

The semantic sources are the effective native/web navigation (eeb9032 RootView, web `index.html`,
`v23-core.js` and vetted locale IDs in Academy). Some raw web UI strings contain translated
JavaScript fragments, visible in the ar/zh-Hans UI dictionaries, so those dictionaries are not
blindly imported. The text is an independently authored first pass; a native speaker and
physical device check are still required. Shell labels, home, settings and Academy selection
are localized; individual Mission Editor, Workspace, Live Intelligence, briefing article and
other leaf screens are not fully adapted by this change. The scope notice appears in each
of the 16 settings languages. Numeric count isolates prevent RTL punctuation displacement.

Portable verification: `ShellLocaleTests` checks all 16 copies against the actual Academy index,
selection and unsupported-locale fallback, distinct Chinese/Arabic wording and bidi direction.
Compile Apple-dependent SwiftUI with Xcode before releasing. Verify on physical iPhone:
switch without clearing history; return from Academy after changing its language; Arabic
navigation/back affordances and mixed digits; Chinese wrapping; largest Dynamic Type;
screen reader settings labels; and offline restart.
