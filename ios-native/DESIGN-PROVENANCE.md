# VEKAID Native: identity foundation

Baseline: VEKAID Web `4ed08898fbc87f2257c5e3621ca41d09aff8dbe5`; acceptance tracked in [#164](https://github.com/Vekaid-T-Engine/vekaid-app/issues/164). These components are a foundation, not a claim of product parity.

| Source in the web baseline | Native treatment |
| --- | --- |
| `index.html`, final `.v20-field` and panel overrides | Same original VEKAID atmosphere image, top-aligned and graded behind content, monochrome palette, independent accessible surface roles. No legacy tinted override ported. |
| `index.html`, `#vekaidLaunch` and its inline V path | Native normalized path from the same three points, rounded white stroke, four orbit rings and limited sweep. Orbit is decorative, never device status. |
| `v23.css`, mobile page insets, card and squircle roles, iPhone touch sizes | 18-pt page inset, 26-pt section rhythm, continuous 20-pt panel geometry and 48-pt minimum button dimensions. Dynamic Type is preserved (semantic button/brand fonts; no fixed text-height rule). |
| `assets/icon-master.png` | Historical reference; the native app now uses original near-black graphite and restrained liquid-silver Apple icon variants under AppIcon (Any, Dark and grayscale Tinted). The Web asset and bundle identifier are untouched. |
| Website and native accessibility settings | Reduce Motion suppresses motion; Increased Contrast and Reduce Transparency give opaque surfaces; decorative art is hidden to VoiceOver and does not intercept actions. No localizable UI copy is introduced; only the V and unchanged brand wordmark. |

Integrators: use `VEKAIDAtmosphere()` as a screen background, `VEKAIDPanel { ... }` for grouped content, `VEKAIDOrbit()` with an explicit size for decoration, and `VEKAIDActionStyle(emphasis: .primary/.secondary)` on semantic buttons. Avoid decorating every card with the mark. Screen titles, real state and actions remain with the host views and their localization sources.

Validation boundary: the local checks below do not replace Xcode asset compilation, portrait/landscape snapshots, VoiceOver, Dynamic Type and accessibility-setting checks on iPhone. The existing macOS IPA workflow checks the submitted catalog and inspects the actual packaged app, not just the source files.

`python3 ios-native/Tests/check-design-assets.py` verifies source identity, format, target wiring, canonical V and static access commitments. Run `xcodebuild` via the existing accepted pipeline (or local Xcode when available) to type-check SwiftUI and exercise `DesignTests`; capture visual evidence after screen integration.

## App icon and launch identity

`Brand/` holds scalable SVG masters for reuse. `python3 ios-native/Brand/render.py` regenerates the PNGs with Inkscape and Pillow. No external images, logos or fonts are embedded. The system applies the app icon mask; the image fills its square. The same historical stroke coordinates and nominal stroke width are reused in the static iOS launch storyboard, the SwiftUI launch ident and the home radar. On systems without custom Dark and Tinted appearances, the default icon remains available. The display name is VEKAID.

The iPhone IPA workflow records the exact packaged display name, launch storyboard, primary icon files and Assets.car metadata. Appearance switching on an actual iPhone remains a separate acceptance check.
