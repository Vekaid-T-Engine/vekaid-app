# Preview lot 01 — action hierarchy and isolation (20 December 2026)

Scope: isolated native product preview PR #181; parent c480acd58cc8cf06109d69d7c322e59c794b5c37. No change to Codex's branch or production. No new dependency, service, entitlement, purchase, or tracking.

## Source and adaptation
Owner-supplied 61.7 s video, SHA256 155eb73b0aa0731b1e915492829468dad0cf224c9a917c3419518f583af12442. Sampled the whole video and a denser 31–49 s window. Only visual content and on-screen words were accessible, not the audio. The media is not redistributed.
- 0–22 s: Spotify, Chess and Headway examples establish the contrast between a dominant action and a restrained surrounding UI. Adopt the principle, not their assets or appearance.
- 22–32 s: the distinct element draws attention; two competing highlighted plans undermine the distinction.
- 33–39 s: single solid CTA with quiet back/skip.
- 40–43 s: one chosen subscription plan.
- 43–49 s: size, shape, spacing and text, not hue alone.
- 50–58 s: ask a real person which action they would take within three seconds. This is a proposed usability test, not measured conversion.

Existing rules refined, not renumbered: PUV-06/07/09, VID-09, anti-AI-slop, UX Hick, commercial transparency. References: Apple HIG Buttons (https://developer.apple.com/design/human-interface-guidelines/buttons), Apple HIG Color (https://developer.apple.com/design/human-interface-guidelines/color/), W3C WCAG 2.2 contrast minimum (https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html). Preserve equal treatment for peer choices; isolate CTA with style, whitespace and explicit labels. Keep system/provider conventions, especially Apple's own sign-in button, and native navigation, semantic states and accessibility sizing.

## Product changes
- VEKAIDDesign: existing titanium token becomes the single solid CTA fill, dark legible text, a neutral high-contrast fallback, stronger size and plain quiet action style. Disabled actions no longer show an enabled-looking filled accent.
- Home: real next mission action first, missions/workspace secondary. Work: full-width structured create until quick title is valid, then only quick add gets prominence. No new data flow.
- Academy: real review action is dominant; tools are secondary. Intel: actual daily briefing action leads; live/code and source navigation stay neutral; old preview marker removed.
- Profile: account route is the focus; existing personal settings remain. Product tile system propagates hierarchy to Studio's featured route.
- Welcome: one main goal CTA, secondary account and guest routes are plain. Goal-picker choices remain peers with no arbitrarily preselected goal; optional skip and back are text.
- Sign-in: one available provider dominates; when none can authenticate, the real working guest path is the CTA. Preserve official Apple, honest inactive states, all routes and privacy. Email verification takes precedence when pending.
- Premium: one explicit selected plan, checkmark and outline independent of color; neutral equal-size alternatives and honest savings as text, not a second highlight. Only real StoreKit offers; if the default is missing choose an available offer. Restore remains a visible text action. No change to prices, entitlements, terms or purchase logic.

## ProofGate
Local source checks: 11 Swift files, 0 detected errors; prior literal accessibility identifiers retained except the intentionally removed debug proof marker; no new raw colors in screens; lexical delimiter smoke check and diff whitespace check. CTA graphite text against existing titanium 6.53:1; titanium against the four neutral elevations 6.53, 6.10, 5.56, 4.73:1 (computed sRGB WCAG formula). New XCTest contrast checks and UI journey assertions for primary/guest geometry and mutually exclusive StoreKit plan selection added, **not executed** here. Local environment has no Xcode/Swift.
Limrun compilation / installed preview / before-after screenshots / interaction / three-second user test: **pending** for this exact revision. Security review: inspect diff for boundaries; no auth credentials or storage/purchase implementation touched; independent review still required before release. Full native CI intentionally not triggered (zero additional budget policy). Do not merge or claim release readiness. Roll back with a subsequent revert on this preview branch; never force-push native branches.
