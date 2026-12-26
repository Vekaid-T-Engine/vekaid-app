# VEKAID — Apple-native interaction adoption and release gate (26 December 2026)

This is part of the original 45-screen review and scope extension, not a substitute for either. No paid services, extra dependencies or private-runner usage. No IPA until the owner has reviewed actual candidate captures and motion recordings. Existing Figma Starter limit remains unresolved.

## Official implementation references
- [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
- [Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views)
- [Landmarks sample](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass)
- [GlassEffectContainer](https://developer.apple.com/documentation/swiftui/glasseffectcontainer)
- [HIG](https://developer.apple.com/design/human-interface-guidelines/)

Use relevant system controls, not every unrelated Apple SDK (e.g. ARKit, health data or payments without purpose). Preserve original VEKAID content and identity; no imitation of proprietary third-party application screens.

| System feature | Candidate source change | Evidence |
|---|---|---|
| System TabView / tab bar | On iOS 26+ restore default tab bar, remove custom sibling dock; keep legacy fallback only on older iOS | 5 real tabs, selected/returned state, scroll, drag, RTL, no obstruction |
| System navigation bars/scroll edge | Stop installing opaque custom UINavigationBarAppearance on modern iOS | Scroll and push/pop recording |
| Liquid Glass material | Remove 42% graphite overlay from former dock material; use correct native interactive API in compatible source | True native system tab bar, no competing dock |
| Interactive glass | Custom contextual chip material uses .regular.interactive() on modern iOS where motion allowed | Touch and release, selected/disabled contrast |
| GlassEffectContainer | Scope filters in command search and anchored selectors grouped | Adjacent material and transitions under real movement |
| glassEffectID | Stable identifiers within scope namespace | Filter transition recording, no duplicate IDs |
| glass/glassProminent | Official ButtonStyle on existing primary and secondary actions (Home, Work, Academy, onboarding, guest, account, release, Intel) | Native control captures, action success, disabled states |
| System sheet | Search sheet uses system background, removes custom 72% veil on modern iOS | Open/dismiss and actual search |
| Native filters | Work filter real Apple track without opaque veil; selection/state logic retained | Screenshot and workflow test |
| Native search, menus, confirmation dialogs, sheets, toggles, keyboard, refresh | Already present on real routes; preserve existing behavior and record | Source and onscreen checks per route |
| Numeric content transitions, zoom push/pop, press feedback, haptics, reduce motion | Retain existing working code; adapt to system appearance | Video and accessibility settings |
| Accessibility | Older OS fallback, native accessibility options, app-specific large/opaque controls where necessary | Dynamic Type, contrast, reduced transparency/motion, RTL |

The native system replaces the custom dock on modern iOS; legacy visual shape and custom drag/clamp behavior cannot be assumed identical. Validate actual drag, tab reselect and accessibility before promotion. No claims of native screenshots or build success without artifact tied to exact SHA. Previous run 51871055191 failed/cancelled before producing reviewed evidence; consolidate all candidate changes into a single new public macOS simulator run. No IPA workflow on this branch.

## Seven gates
Brief and references documented; design contract extended; available Figma work still quota-limited; source changes require compilation; workflow adds a new native tab/filter/search test; native motion recording and complete screen review still mandatory. Release remains blocked pending owner acceptance.
