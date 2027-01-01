# Video 12 — App Store editorial nomination (VEKAID)

Status: **local draft, not submitted**. 26 December 2026. Budget increment EUR 0. No runtime change, account creation, paid campaign, IPA, App Store Connect action or merge. This is an optional release opportunity, not an App Review requirement.

## Source and decision
- Original: 2d3b4fcee25342d59f567836601dfc89.mp4 (66.97 s), SHA-256 `ad4408b88c3c60e4eaf7a9dfa5a025dad5870e585277a03414d18592e0e0e4eb`, @GUHMP4. Visual and caption sampling; audio not transcribed. Historical duplication not established.
- 00:00–00:17: organic acquisition premise. 00:19–00:27: Featuring > Nominations, three categories and description. 00:40–00:47: design, innovation, distinctiveness. 00:54–01:06: editorial placements and submission reminder.
- Verified Apple guidance: [nomination procedure](https://developer.apple.com/help/app-store-connect/manage-featuring-nominations/nominate-your-app-for-featuring/) and [editorial selection](https://developer.apple.com/app-store/getting-featured/). Selection and downloads are not guaranteed. Editorial consideration also depends on usefulness, accessibility, localization and the quality of the product page. Apple recommends at least three weeks in its submission guide; for broader consideration, plan up to three months ahead.
- Existing store listing and evidence gates already cover many criteria. New contribution: a specific launch pitch, supporting evidence map, and repeatable submission procedure. No artificial in-app marketing UI.

## Draft nomination — first free release

| Field | Draft |
|---|---|
| Name | VEKAID — From learning to action |
| Type | App Launch (first public release; use App Enhancements if the release is already live and this is a substantial update) |
| Platform | iOS; iPad only if candidate is qualified for it |
| Date / range | TBD by owner; choose only when release schedule is credible |
| Countries and localizations | Match actual enabled storefronts and validated translations. Initial editorial pitch in FR and EN. |
| Priority | First public launch; owner confirms date and scope |
| Submission | Blocked until appropriate App Store Connect access, owner approval and verified candidate evidence |

### Description (EN — draft)
VEKAID helps people learning IT turn knowledge into practical work. Instead of separating study plans, personal tasks and technical reading into unrelated tools, it brings them together in a native workspace. Learners can explore Academy paths, organize missions and notes, and read a source-linked technical briefing. Guest access and local content make it possible to get started without creating an account; some connected services require internet access. Our first release is planned to be free. We want to make the journey from learning a concept to applying it in everyday practice more approachable.

### Description (FR — draft)
VEKAID aide les personnes qui apprennent l'informatique à passer de la théorie à la pratique. Plutôt que de séparer parcours de formation, tâches personnelles et lecture technique dans plusieurs outils, l'application les rassemble dans un espace natif. L'utilisateur peut explorer les parcours Academy, organiser ses missions et notes, puis consulter une veille technique accompagnée de sources. Le mode invité et les contenus locaux permettent de commencer sans créer de compte ; certains services connectés nécessitent Internet. La première version est prévue gratuitement. Notre ambition est de rendre plus accessible le passage de l'apprentissage à la mise en pratique.

### Helpful details — draft, verify before use
- The native interface connects Academy, Work and Intelligence using the existing graphite/titanium design identity, without claiming a proprietary technology or being the first in the market.
- Evidence of genuine accessibility: VoiceOver, Dynamic Type, reduced motion/transparency and contrast checks; only report actual tested capabilities.
- Mention the developer's learning journey only with Kevin's approval; no fabricated community statistics, awards, testimonials, downloads, team size or endorsements.
- The free launch does not promise future Premium features, cloud synchronization, AI services or unrestricted offline network content.

## Evidence map (all pending for final candidate)
| Editorial dimension | Existing VEKAID work to demonstrate | Evidence to attach or reuse |
|---|---|---|
| Practical value | Guest entry → Academy → mission/note → sourced briefing | Real candidate screen recording with synthetic data; reuse the release journey |
| Visual and interaction quality | Native identity, responsive corners, semantic colors, optical alignment | Authentic candidate captures; light/dark where applicable |
| Distinctive approach | Learning paths, personal tasks and technical reading in one workspace | Demonstrate actual sequence, no unsupported uniqueness claim |
| Accessibility | Dynamic Type, VoiceOver, motion and transparency settings | Candidate accessibility results and recording |
| Localization | FR/EN metadata and supported native locales | Proofread claims, actual locale screenshots, RTL as applicable |
| Product page | Existing store-metadata-free.json | Authentic export with exact SHA; no mock data mistaken for live data |
| Release quality | Existing Video 03 gate, local diagnostics, privacy/support | Reuse exact candidate evidence; no new unnecessary tests |

## Workflow (after final validation; optional, separate from App Review)
1. Use [VIDEO03-QUALITY-GATE.md](VIDEO03-QUALITY-GATE.md) and [../APP-STORE-READINESS.md](../APP-STORE-READINESS.md) to identify verified evidence. Confirm free launch, dates, platforms, territories, and real public URLs.
2. Select the app in App Store Connect, open Featuring > Nominations, start a single nomination and choose the matching category. For later substantial functionality use App Enhancements; for actual new content or events use New Content. Do not send duplicate nominations for cosmetic changes.
3. Copy the matching description, revise to match the delivered candidate and dates, add approved helpful details and up to five supporting URLs. Candidate screenshots, video, press material, and TestFlight link may be considered only when they exist and can be accessed without private data or credentials. Verify rights and live URL permissions.
4. Save as a draft. Do not import CSV for a single draft, because Apple notes that CSV imports submit automatically. Owner or authorized role confirms text and explicitly submits; keep exact content, date and confirmation in release records. No submission is claimed here.
5. If Apple requests artwork, follow its then-current specifications, reuse licensed VEKAID assets and actual candidate captures, no paid purchase. Track outcomes using available App Store Connect data only after launch; do not claim attribution or promise traffic. If not selected, release normally without paid acquisition.

The developer account/distribution constraint remains outside this task; nomination is not itself a reason to pay or delay the free release. No additional runtime data collection, SDK, notification, network request or local test is necessary for this editorial document.
