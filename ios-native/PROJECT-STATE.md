# VEKAID native — functional expansion handoff

## Règle permanente de validation VEKAID — 30 décembre 2026

Cette règle remplace tous les anciens critères, listes de tâches et consignes de reprise contradictoires, y compris les mentions historiques ci-dessous. Elle s’applique à tous les intervenants et aux prochaines reprises.

- Seules validations autorisées sous Windows/WSL : revue de code, `swiftc -parse`, harnais Swift purs, scripts Python, `git diff --check` et vérification GitHub. Choisir les contrôles pertinents sans répéter ceux déjà acquis.
- Accepter le travail sur les preuves obtenues dans ce périmètre. Aucun autre contrôle à demander, à substituer, à programmer ou à maintenir en attente. Aucun blocage ni boucle pour une exécution hors périmètre.
- Distinguer « vérifié statiquement », « exécuté sous Windows/WSL » et « non exécuté sur iPhone ». Cette dernière mention est une limite factuelle uniquement. Les fichiers de tests natifs peuvent être livrés comme code source sans obligation d’exécution.
- Conserver les preuves historiques sans en déduire une validation sur appareil. Aucun changement de production ni dépense supplémentaire.

Updated: 2026-12-29. Scope: native iOS product. This is a working status register, not a release approval.

## Branches and verified inputs
- IPA 69 release candidate: `candidate/native-personal-experience-20261229`, commit `bf7becfc330b39e5bf218e0979438d5d64dedfdf`. Preserve its exact revision until the owner authorizes packaging; no new expansion code has been merged into it.
- Expansion: `candidate/native-functional-expansion-20261229`, last functional commit `048859f68dfa50f88787b0346de5ddffd2e1dc2d`. Read the branch head before writing.
- Live briefing: [published status](https://github.com/Vekaid-T-Engine/vekaid-app/blob/briefing-live/refresh-status.json), recovery run [52544808611](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52544808611), publication `bb971d963eb6b91453168ef3c823e755b8481015`: 15 source articles, 15 translations per article. The exact artifact is embedded in the IPA 69 candidate.
- Translator fix on main: `9871bca9c85a00a358caa51396aef410520a308b`.

## Functional expansion: implementation without executable validation
| Proposal | What's in the expansion branch | Remaining |
|---|---|---|
| B.1 publication safety | Bounded read of exact live status, separate from existing edition/cache; display failure/no-new/published | Retry schedule, device acceptance |
| B.2 portfolio | Explicit selection, preview, offline HTML and paginated PDF exports; self-reported disclaimer; register format unchanged | Mission-linked record and draft/validation semantics, device export verification |
| B.3 Second Brain | Article capture, deterministic ID, v21 backup preserved; weekly notes, local review dates, Markdown export | Academy/mission capture, decision links, reversible deletion, localization |
| B.4 Academy | Existing SRS and catalogue preserved | Adaptive queue, durable session, evidence-based mastery, case practice |
| B.5 verified status | Local observations only, no automatic network request or authentication, no secrets in report | Observation history and freshness UI, remaining localization |
| B.6 Connect | Existing bridge, auth and revocation untouched | Session lifecycle, diagnostics, manual Windows+iPhone validation |
| E.1 progressive news | Essential / explanation / sources, technical sections selected from existing content | Standalone linked glossary, editorial quality review |
| E.2 attachments | No implementation yet | Local bounded attachments + hashes, private by default, verified import/export |
| E.3 incident notebook | Four manual incidents with guided prompts, saved audit entry; no remote action | Branching rules, evidence linkage, device testing, translations |
| E.4 career goal | Local active goal, archives, target date, 1–3 skills, evidence-aware next action | Weekly milestones and notifications if accepted, localization |
| E.5 learning thread | Explicit start, persistent stage / skip history, reopen from Home, source link | Direct lesson/mission/evidence linkage, full source retention, localization |
| E.6 search | Local in-memory search across briefing, Workspace, Academy, missions, evidence with source/date | Exact original destinations for all entries, highlighted excerpts, performance measurements, localization |
| Role playbook | Six differentiated routes on Home plus role-specific Workspace templates inherited from IPA 69 | Full role-driven ordering, priorities and cross-module acceptance |

## Verification status
Source changes were committed in four small lots and selected files read back against their submitted contents. No Swift compiler is installed in this execution environment. No simulator, full regression suite, device run, or IPA compilation was launched. Do not mark new functionality as executable or device-validated. New UI strings are partially FR/EN only; briefing and portfolio core labels have 16 language rows but still need language review.

## Working rules and next action
Budget additional 0 EUR; native SwiftUI, no WebView/PWA, owner uses Windows+iPhone. Preserve identity Graphite/Liquid Silver/Titanium Blue, existing user data and all historical schema decoders. Do not touch IPA 69 candidate, main, briefing-live, Guardian, Harness or other missions when working on expansion. Never disable checks or publish credentials. Start separate branches from the current expansion head, with explicit file scope. No simulator or repeated tests; any new execution requires owner's agreement. Keep old data importable, don't claim skills verified from self-reported text or attachment hashes. Record evidence with commit SHA and limitations. Merge only after conflict review and owner agreement.

Primary pending work for a complementary agent: Academy adaptivity (B.4), evidence attachments (E.2), Connect (B.6; no protocol change without review), plus targeted review of expansion compile risks and missing localization. Leave already implemented modules intact; propose patches separately when necessary. See `ARCHITECTURE.md`, `DESIGN-TITANIUM-BLUE.md`, `ACCOUNTS-ARCHITECTURE-DECISION.md`, `APP-STORE-READINESS.md`, `RECETTE-AUTH-P0.md`, and GitHub issue #164 for existing decisions.

## DeepSeek integration update — 29 December 2026
- The owner supplied a new prioritized integration specification. P0 comes before packaging; P1 (reliable briefing, diagnostics, progressive explanations, portfolio, attachments) and then P2 (Second Brain, adaptive Academy, unified search) remain isolated from the IPA 69 candidate until explicit release approval. Previously implemented P3 work is retained on this expansion branch, not published or expanded.
- H-1 synchronized narration P0: separate branch `candidate/native-voice-sync-20261229`, commit `32c0ea1a9850cd7ccb629cdb2c798a2b0b1c8ade` based directly on IPA 69 candidate. Only NativeBriefingSpeech.swift and NativeBriefingView.swift changed. UTF-16 delegate ranges + NaturalLanguage sentence segmentation, sentence emphasis, block scrolling, pause/resume, stop and pre-play rate selection, 16 new control translations. Existing installed voice selection and foreground-only security behavior retained. Not compiled or device-validated; background and lock-screen playback deferred deliberately; scroll is per block, not exact line. Review and integrate this P0 delta separately before approving a new IPA SHA.
- Live run [52546310075](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52546310075) failed at publication and outcome recording because the live branch had already advanced; logs show all 15 language translation jobs succeeded and the edition validator reported 15 items, 15 translations each. The anti-rollback guard correctly kept the newer recovery snapshot. The authoritative live status is still published, 15 Dot verified/selected, run 52544808611. Do not retry merely to make a run green. Guardian last observed run 52542879317 failed independently; do not modify it.
- Email verification direct in-app fallback and recheck on return exist in IPA 69 candidate; Firebase delivery/spam, acceptance, and Face ID remain device/backend acceptance items. No fresh native IPA run observed. Do not attest functional completion or a no-regression guarantee.
- P1/P2 acceptance gaps as above: especially attachment hashing/import, glossaries and editorial questions, freshness history, adaptive competency model, cross-module capture, review rules and search destinations. Keep the existing binary Academy grading until explicit H-7 approval. All attachment OCR and evidence exports private by default, no cloud.

## IPA 69 P0 follow-up
- Owner requested integration before packaging. Release candidate fast-forwarded from `bf7becfc330b39e5bf218e0979438d5d64dedfdf` to `459fe2b42a7cf44f4f8e37db856e97ca42b27d19` (voice P0 plus authenticated lock-disable action and six distinct Work section orders; all tools retained). No compilation or simulator run performed. New exact reviewed SHA must be configured by the maintainer before the existing workflow dispatch. Do not use the older candidate SHA or compile the expansion branch. DeepSeek should reconcile the new P0 base before any later expansion integration; preserve both branches and inspect conflicts.

## Owner-requested cumulative IPA 69 integration
The owner explicitly requested that all completed source changes be integrated into the IPA 69 candidate now, rather than remain isolated. The merge combines P0 459fe2b42a7cf44f4f8e37db856e97ca42b27d19 and expansion c6d48bda75b5e19d47ce78012f373e9a08bdd6ab. RootView merges both role order and new module routes. Briefing reading modes and narration now share canonical section indices; playing selects full explanation mode so all spoken text has a visible destination. No compiler, simulator, device run or release was executed. Remaining gaps in the table are unchanged and must not be reported as completed. Do not rely on the older release SHA.

## IPA 69 follow-up — adaptive priorities, reading accessibility and diagnostic history
- Base candidate: `808d593b2d05d63cb10a69105464ab369f972a2c`. Changes in this commit are native code only; no dependencies, billing, external credentials, or other missions changed.
- Academy: daily queue now takes the whole existing catalog and prioritizes previous due mistakes then role-specific cards in the chosen order, then other due cards. It retains daily completion/reset rules and unchanged binary SRS grading, certification storage and backup. One targeted new unit test was added, not executed. Exact session checkpoint restoration and evidence-linked mastery still need implementation.
- Briefing: IT operations preferences now include systems/network/infrastructure, actual published categories were checked against the pinned 15-article edition. Approved local photography is selected by profile/focus; no new photo rights or assets introduced. Filters reset on profile/interest changes. Narration honors both system and VEKAID reduced-motion settings. Publication metadata retries a transient connection once, not malformed responses or rate limits. No change to source publication or validated edition cache.
- Profile: role-specific actual module shortcut is also exposed in Profile, not just Home. Beginner project acceptance matches its actual memory/storage learning objective.
- Verified status: manual local observation snapshots are retained (12 maximum, 64 KiB), with freshness label and explicit clear; unreadable history is not overwritten. No credentials or account identifiers recorded; historical text retains the language of observation. Unified search previews now center on and emphasize matching text rather than always clipping the start.
- Remaining orange: genuinely renewed photography beyond existing assets; device validation (email delivery/link, Face ID, gestures, visual contrast and narration, export, Windows Connect); exact search destinations; E.2 attachments and OCR; B.3 capture/decision links and reversible deletion; B.4 persistent checkpoint/evidence mastery; other incomplete expansion items and full 16-language coverage. The code has not been compiled, simulator-tested or device-validated. No release approval, no IPA, no additional spending. Do not mark the remaining items green solely on source changes.

### Second Brain and briefing follow-up
- Base `e42827fdd4961360afc685c3afd3110ae24ca90d`. Explicit capture of Academy lessons and already saved missions into the existing v21 notes store, stable source IDs, duplicate prevention, no change to progress or mission completion. Source identifiers included in the note, but direct navigation from notes back to all sources is still missing. Existing article capture stays intact.
- Last deletion may be undone while the Workspace view is alive, restoring original entry identity, date and position, without overwriting conflicting entries. No durable trash across launches; that remains a separate requirement. One new targeted restore test added, not run.
- Briefing article detail exposes the existing local learning glossary where recognized terms are found. This is not a standalone linked glossary, and editorial completeness still requires review.
- No compiler/runtime validation; no IPA dispatch; all previous constraints remain unchanged.

### Private evidence attachments follow-up
- Base candidate `4de9b2fcf9b759a9b119aea595efa616de10eaba`. E.2: added native attachment screen to each saved skill-evidence record, using account-local sidecar archives without changing the existing v1 evidence register or backups. Three files per proof, 5 MiB each, 40 PDF pages, 40 megapixels per still image, 64 MiB total encoded archive storage per active space. PDF/JPEG/PNG/HEIC/HEIF validated from actual media; SHA-256 verified on read, import, export and preview. Explicit import merges only the same evidence ID, deduplicates by digest and rejects the whole update on conflict/limit. No automatic uploads or synchronization; device file protection and backup exclusion for sidecar folder. Existing explicit full personal export includes originals, as disclosed in UI. Text-only proof backups remain unchanged; attachments have their own explicit archive export/import.
- Native Quick Look preview with protected temporary file removed on dismissal; local Vision OCR / PDF text extraction on demand, first five PDF pages, output capped at 12,000 characters, no OCR persistence. Imported photos are selected from Files (not directly from Photos library). SHA-256 is integrity only, not certification or proof of authenticity. All new attachment UI labels have rows for the 16 supported languages; no device/linguistic review yet.
- Targeted tests for digest tampering, cross-record archive rejection, merge deduplication, input bounds and locale rows added, not run; Swift compiler and iPhone unavailable here. No compilation/IPA dispatch or costs. Device validation remains required; no changes to Guardian/Harness or CI guards.

### Academy daily checkpoint follow-up
- Base candidate `b6535fedafc2ca678634c15d1a68b72ff3405c5d`. Daily queue, shuffled answer positions, current position, result counters, wrong IDs, and current feedback persist in the existing account-local Academy progress file. Resume and last results are explicit routes; a saved answer and its checkpoint are committed atomically, navigation advances only after successful checkpoint persistence. Existing binary review calculation, history and certification data stay unchanged. Restarting the daily counter clears only the checkpoint, not the reviews. Older progress files continue to decode with the optional checkpoint absent. Practice/domain-specific sessions remain unchanged; evidence-linked mastery is still incomplete.
- Added three new UI strings in all 16 supported languages; static row lengths checked. Added a targeted on-disk round-trip and duplicate-answer prevention test; not run (no Swift compiler or iPhone here). No simulator, CI dispatch, release approval, or spending. Current native code and physical acceptance still need validation; do not mark as device-validated.

### Persistent Workspace trash and exact search routes
- Base candidate `41a12abcac8191b3112645cfc0e12011e4f96a4c`. Workspace deletion now journals up to 20 entries locally before removing the active entry. Existing v21 snapshot and backup contract unchanged. Restore preserves identity, original date and relative position without overwriting a newer entry. Explicit permanent removal from the local trash; capacity requires manual cleanup (never silently evicts), unreadable journal prevents new deletions. A failed/interrupted delete keeps the active copy; a restored record is not presented as a deleted entry. Journal protected at rest on iOS; ordinary Workspace JSON export excludes trash, full local personal-data export may include it.
- Unified search now routes each result to the original native article, exact Workspace entry editor, curriculum lesson, mission editor or individual evidence detail (including its attachments), with the standard edit and persistence contracts. Missing IDs fail visibly, selected records are reloaded; pull-to-refresh reloads the search data. No new external index. Search performance and behavior need device validation.
- Six new Workspace copy keys added for all 16 supported languages; static row lengths checked. Added targeted restore and conflicting-live-entry tests; not run (no Swift compiler or device). No changes to already validated tests, publication, CI guards, dependencies, other missions or budget. Decision links from notes and remaining portfolio/learning expansion and device checks still pending.

### Source navigation, shared glossary and native photo picker
- Base `a6df2385d78f8fd4a2b066942144bd4de406e436`. Captured Academy and mission IDs open the exact live record through the normal native views. Article links require the captured URL's SHA-256 to match the note ID and a public reference URL; the offline edition opens the original article when available, otherwise an explicit external-source link is shown. No silent network fetch. Mission edits retain the shared stale-write check. Arbitrary user-authored decision-to-decision links are still not implemented.
- Existing Academy read-only dictionary is reused for a shared technical glossary (19 terms including 11 additional common network, AI and data terms). Academy and briefing contextual terms now open the same catalogue filtered to the term. Definitions FR/EN, existing fallback for other languages visibly stated; comprehensive translations/editorial review remain pending. No new quiz grading or curriculum replacement.
- Native PhotosPicker now allows one selected photo at a time (system scoped access, no broad library permission); file transfer uses the existing bounded read, validated still-image types and attachment archive/digest merge. Existing Files/PDF import preserved. New photo button copy checked for 16 locales. iPhone tests for Photos, source navigation and accessibility not run.
- No compilation or simulator run, no paid services or workflow modifications. Remaining source gaps: portfolio draft/mission-linked semantics, evidence-linked learning/mastery (do not change binary grading without explicit H-7), manual decision links, deeper career/incident/thread links, Connect lifecycle, genuinely renewed photography and comprehensive localization. Physical and backend checks remain outstanding.

### Mission-linked evidence and private portfolio drafts
- Base `0cbcaa6f75c13c9ac1fff1c1df527a63a7cf49ad`. Each saved mission opens an explicit form to select skill, document real work and save a self-reported proof; no completion or certification state is inferred or changed. The existing register ref field stores a portable `vekaid-mission:UUID` reference and preserves older proof backups. Saved related evidence is listed from that mission; the original mission and content remain untouched. Existing portfolio preview/HTML/PDF reuse the same proof model and omit internal mission UUIDs from shared exports.
- Portfolio selection can be saved as an account-local draft (IDs only, bounded validated storage), resumed explicitly or cleared. Export requires a fresh review confirmation in the preview; no share, publish or certification is automatic. Full CV generator still separate.
- Eight new portfolio/mission labels have all 16 language rows (static counts checked). New targeted reference-redaction and backup-compatibility test added, not run; no simulator/compiler/device available. No other missions, live edition, CI guards or costs changed.

### Natural native narration
- Base `555c70f2401c778ca98f0a3ae563cde23a7a0575`. Owner's prior preference: calm, expressive, intelligible AI-style narration, inspired by ChatGPT voice; Chatterbox and Magpie were discussed for research, not authorized as a paid/cloud production dependency. Native Apple speech remains the current zero-cost/offline engine. No external model or provider was added.
- Split original article text into canonical titled/paragraph blocks with short natural pauses; queued Apple utterances, UTF-16 sentence highlighting and monotonic progress across blocks, unchanged article text and exact locale/script selection. Correctly distinguishes premium, enhanced, standard voices; locally preview a sample before reading. Reading rate persisted per article language; unavailable voice explicitly indicated. Controls and samples in 16 locales, row widths statically checked. Foreground-only playback preserved (stops on screen departure/background), no lock-screen or new background entitlement.
- New targeted tests for UTF-16 offset/canonical block mapping and voice copy added, not run; iPhone listening quality, interruptions, and actual highlighting need device validation. The native voice cannot be promised indistinguishable from ChatGPT/Chatterbox/Magpie. No additional spending or IPA dispatch.


### Native CV generator
- Base `919ae98ae06496cb9ab767713789452a6d0bb183`. Portfolio preview opens even without evidence; explicit CV mode adds user-authored name, role, optional contact, profile, experience, education, declared skills and languages. Selected evidence remains opt-in, self-reported, and internal mission UUIDs are excluded from exports. Name and role required, bounded fields, no automatically invented qualifications. Existing HTML/PDF layout and page engine reused; sections without user data omitted. Explicit review required again after edits or mode changes.
- CV form can explicitly save/resume/delete a protected account-local draft; no automatic sharing or provider. Eleven new labels in each of 16 locales, checked for row length. Added targeted optional-field, escaping, validation and serialization test, not executed. PDF typography and actual iPhone form/export require device review. No new dependencies, spending, simulator or IPA dispatch.


### Academy practical evidence
- Base `0bd3a496ad4d0b8c6368270c890e939d385cef3c`. Every Academy lesson's existing practice section now links to a form to document actual outcomes, choose a skill and evidence kind, and list/open previously documented outcomes for that exact lesson. Stored via the same protected, bounded evidence register with a portable lesson ID; internal IDs are omitted from public exports, backups remain schema-compatible. No quiz score, review schedule, progression or certification state is inferred or modified. Portfolio register entry also names CV.
- One new interface label translated into 16 languages; static row widths checked. Targeted reference and backup test added, not run; no simulator/compiler/device available. No changes to other missions, live edition, billing or workflow policy.


## Build 70 candidate — owner physical review, 29 December 2026

Branch `candidate/native-build70-20261229`, original build 69 base `4b10a96997985f02aee94c235ccc528ca098c650`. Six source commits through `74c655551d62b9a1a6a59fe292c02670b39ba054` before this status record. The base and main are preserved. No new paid service, simulator, full regression rerun, manual GitHub Actions dispatch or IPA generated. Compare and inspect the branch head; status is source implementation only.

| Owner finding / DeepSeek area | Actual source change or inherited implementation | Remaining acceptance / implementation |
|---|---|---|
| Startup | Existing seven questions retained; explicit account or guest screen for first entry and legacy guest once; new native graphite welcome backdrop, email page styling. | Physical install, existing/new account routing, cancellation, accessibility, localization. |
| Personalization | Role Studio ordering and instructions, work role next tool, goal-first Home, four additional topic choices, role/interest news ordering that keeps complete feed. | Stronger individualized curricula, field-level profile/goal/time acceptance, all six roles on iPhone, complete photo renewal. |
| Studio | Existing missions reopen the normal editor. Image import, bounded filter/crop JPEG output; video import, preview and trim MP4; shortform script structure, teleprompter and text export; speech voice/rate controls, audio import/play and native CAF narration export. All explicit user actions and local file processing. | Generative media engines not integrated; video assembly/subtitles/storyboards, recording/transcription/waveforms and project persistence for toolkit drafts still absent. Output quality and native compilation unverified. Image output downsampled to max 3072px for memory. |
| Voice | Installed Apple speech still available, existing synchronized reading inherited; real audio file export in Studio. | Human-like offline neural engine research/build/integration and benchmark (French and English), uninterrupted/lock-screen playback. No claim of ChatGPT-quality voice. |
| Email | Localized Firebase action request and redesigned native form. `AUTH-EMAIL-PRESENTATION.md` specifies configurable templates and physical checks. | Actual Firebase console template, sender reputation, clickable branded verification button, brand logo, provider/DNS verification. No production Firebase settings modified. |
| Visual | Distinct welcome optics, reduced main optical blur, reused four approved photos across Studio instead of single repeated asset. | New approved distinct photographs globally, physical checking brightness/contrast and animated visual fidelity; no AI-generated asset added. |
| Daily briefing | Current live status exact run 52544808611, 15 Dot verified and selected, observed separately; Dot's existing 7:00 task prompt updated to diversify editorial topics, retain all publication controls. Account-local read/unread dots/count and bounded foreground connection-only retries in source. Metadata fallback copy clarified. | The new editorial guidance has not run; new story quality/coverage, diverse source validation, exact article explanations, glossary full translations, authored comprehension questions/timelines. Do not treat count as editorial quality. |
| Career | Direct Work navigation to career goal, evidence, portfolio/CV + account-local role-based interview practice (manual prompts and drafts, no invented credentials). Existing PDF and HTML export reused. | Weekly milestones/report, interview sophistication, physical exports. |
| DeepSeek retained | Existing local evidence attachment validation (including OCR preview), Academy daily checkpoint, linked mission/lesson evidence, portfolio draft, workspace trash, glossary and exact search routes maintained from base. | Evidence status/mastery rules, OCR prefilling/text attachments, decision linking, weekly review suggestions, search history/date controls, full translations, Connect session lifecycle, external labs, widgets, Live Activities, Bonjour and Foundation Models gates; encrypted export. These are not marked delivered. |
| Release | Existing release checklist retained. | Per-release revision history/anomaly/acceptance workflow enhancement. |
| CI/release | Branch only, no IPA export. | Source review, Swift compilation on authorized remote CI when ready; actual iPhone acceptance; no simulator reruns requested. |

Do not claim 100% integration or no regressions. A successful source commit is not proof of iPhone functionality. Keep the next candidate separate from the previous IPA and preserve the user's data and other missions.


### Studio practical production, career milestones and public AI resources

- Commit `d68ea3fd637e34fc59ceadf181386ce1ae05044c`: local recording, level display, local-only speech transcription (checks on-device recognizer support), shortform/voice drafts persisted inside the active account, editable timed captions and SRT export, opt-in on-device Foundation Models script drafting where iOS 26 and the model are available, user review before applying. Both app targets receive microphone/speech usage descriptions. No new service or spending.
- Commit `e26d921f4602c3ba13fe5e60bce5d1b55d1b137a`: career goal weekly milestones, check-ins, actual time/outcome, manual evidence selection and explicit shareable text report; optional version-compatible fields. No automated credential claim.
- Apple official resources: https://developer.apple.com/documentation/foundationmodels and https://developer.apple.com/documentation/speech/sfspeechrecognitionrequest/requiresondevicerecognition . Local model availability and privacy guards are actual source changes, not proof of device functionality.
- OpenAI: https://github.com/openai/whisper is open speech **recognition**, not a voice-generation engine. https://platform.openai.com/docs/guides/text-to-speech describes API-backed synthesis, not freely redistributable ChatGPT voice weights; no API charges authorized or incurred. Anthropic: https://www.anthropic.com/engineering/building-effective-agents documents explicit, composable workflows and human checkpoints; the user-visible structured production tools apply this general approach without implying access to Claude internals.
- Isolated neural-voice experiment: branch `candidate/native-neural-voice-20261229`, commit `fb2d77920f747fc3bbec2098c64cf4bb371ae9f3`. Pinned FluidAudio v0.17.7 (Apache 2.0) and Pocket TTS weights (CC BY 4.0), optional consent before model preparation, FR/EN local WAV creation, playback and export. This branch alone raises deployment minimum to iOS 17; main candidate still supports iOS 16. Model download is hundreds of MB or more; exact French size and device feasibility not verified. Existing Apple narration remains available; neural news playback and word synchronization are not integrated. No voice cloning. Dependency resolution, compilation and iPhone listening remain unverified. This experiment is NOT included in the standard candidate and is not a production release.
- No simulator or existing test reruns, no new IPA, no CI dispatch. Remaining items continue to be tracked individually in the prior matrix, with physical acceptance, Firebase delivery and narrative quality not assumed. No claim of full DeepSeek coverage.

### Academy preference-driven workshops
- Base `fb807b39b5c5d9ce504f45bf62d79e846cd45c6d`. The chosen onboarding topic now selects real catalogue domains (all seven specific topics, plus unchanged general mode), prioritized ahead of professional-role workshops without removing the complete catalogue. Topic-only users are no longer automatically labelled as transitioning to cybersecurity; explicit security navigation remains available. First daily core cards favor existing topic IDs over role IDs when not in explicit cybersecurity mode. Suggested practice and daily sessions use the selected 5/10/15/30-minute window and cap new learners at three cards; the manual plan now includes the previously missing 10-minute option. No new progress schema, no change to old review scoring, no paid services or simulator run. This changes actual question selection and route availability, not just headings. Runtime acceptance and thorough locale coverage remain unverified.

### Local release acceptance history
- Base `d4e101f98b72281a3b4f62bb3738934ad4aea098`. Release & Discover now opens a bounded account-local log of explicitly recorded versions/SHA, dates, user-selected acceptance status, anomaly/evidence notes and the current self-reported checklist snapshot. Acceptance or anomaly requires user notes. Individual reports can be explicitly shared; deletion requires confirmation. Up to 100 revisions, never silently discarded; unreadable data is not overwritten. Existing checklist and backup stay unchanged. This log neither changes GitHub policies nor certifies a release, and does not automatically run tests. French/English labels, native compilation and physical acceptance remain unverified.

### Second Brain manual note and decision links
- Base `313bf587d02acf5c505db1100a4067a7b07f5d9a`. Saved Workspace entries now open an explicit native relationship editor. Select an existing note by group/title; the local account graph displays both ends, navigates to the exact entry, handles deleted/trashed targets without silently deleting references and supports explicit unlink confirmation. Identity includes original date and group; no note body rewrite, no remote requests. Up to 500 edges, bounded JSON storage, duplicate/self-link checks and fresh source resolution before writes. Existing v21 portable note backup unchanged; graph is included in account-scoped personal defaults, not the v21 exchange. UI French/English, compilation and physical navigation not yet verified. No simulator or spending.

### Unified search date filters and opt-in history
- Base `203004cbf90cec45677a58d097f62b79dea5a230`. Date filters include today, last seven and last thirty calendar days; items with absent/unparseable date excluded only when filtered. Local search now indexes expanded Academy workshop questions and opens exact lesson IDs via the same Academy detail, not just the 49 pinned cards. Search history is off by default, account-local, stores at most 12 submitted/opened terms (120 characters maximum), removable and automatically erased when disabled. No external index/request. Existing exact result routes retained. French/English new UI, native compilation/runtime unverified; no test rerun or spending.

### Evidence review and Academy linked practical status
- Base `679996d06358dc3bb59a5d103bd3f2de0585aada`. Each immutable evidence record now has a separate, account-local review state: unreviewed, documented self-check, reported external feedback, or needs revision. Review notes mandatory; SHA-256 fingerprint binds review to exact content (not authenticity), and fresh evidence checked before saving. Reviews shown on evidence details and Academy linked practical proof records. No automated certification or grade, no change to binary SRS, no claims of third-party verification; H-7 not altered. Separate bounded data, explicit clear, existing evidence exchange format untouched. French/English labels, compilation/physical verification outstanding; no new costs.

### Attachment text and explicit OCR prefilling
- Base `4d469a80f8f906a44977386cad666194670fea0d`. Accept bounded plain UTF-8 text (256 KiB, reject binary or unsupported control characters; never execute or render as active markup) alongside existing validated PDF/images. The archive still uses the same sidecar size, digest, duplicate and account limits; existing archives remain readable. Older app builds do not understand the newly added text attachment kind. Extracted OCR/PDF text can now be explicitly saved as a text attachment or inserted into the editable evidence review, only up to the existing note limit, without changing any original proof or auto-saving review. Photo transfer continues to reject PDFs and text. New labels FR/EN; no simulator, paid service or compilation. iPhone acceptance remains needed.

### Briefing default explanations and article-grounded comprehension
- Base `69794724c8558ee0ccb69231955dc081b1b3de8f`. Full existing explanatory sections now open by default (short view remains selectable); search includes section headings and bodies, not only title/summary. Native comprehension view offers a source-linked date, source, article-specific section headings, free-form recall and reveal of the actual article explanation for comparison. No invented event timeline, generated factual claims, automated scores, or persistent answers. This is an article-grounded reflection aid, not a substitute for deeper Dot editorial writing or independently authored quiz questions. FR/EN labels and native physical acceptance remain unverified. Publication pipeline and other missions unchanged.

### Studio multi-clip native video assembly
- Base `f9f4aefd847f0aec5a5de1623c333e4470c026db`. Video Studio now opens a dedicated local multi-clip assembler: import up to six clips, reorder/remove, assemble an AVMutableComposition with original intersecting audio tracks, preview and explicitly share MP4. Limit 200 MiB per input, 500 MiB total and ten minutes. Same natural video frame geometry and preferred transform required; mismatches rejected rather than silently cropping or rotating. Temporary copies removed on departure, no network or new provider. This is a simple timeline assembly, not a generative video model or arbitrary multi-track compositor. FR/EN, actual footage/audio alignment, native compilation and device output not yet verified.

### Weekly Second Brain review and video timing follow-up
- Base `bf52873d874b9407a95a401e831b71ef06e43c2d`. Weekly priorities now show actual distinct notes reviewed over the last seven days, due count, and the three oldest/overdue notes with hidden body for recall and explicit review controls. Existing review dates, counts, group backups and account storage are reused; no artificial scores, no automatic writes and no notifications. Entire due list remains available. Video import preserves known container suffix; audio track gaps are explicitly inserted before a later clip to preserve timeline alignment. FR/EN labels; no native compilation or playback validation, no simulator or old test rerun.

### Studio persistent shooting plans
- Base `563e57feb23c0da289653325426b550db8b3bc5e`. Video and Shortform tools now open a shared account-local storyboard library: up to 20 named plans, 40 ordered shots per plan, framing, duration, visual description, narration and sound; actual cumulative timing on the shareable shooting plan. Explicit save, guarded deletion, stale-write and active-account checks, bounded protected storage. Existing missions, scripts and video assembly remain separate and unchanged. This is a manual production storyboard, not generated artwork or video; no remote service. New labels FR/EN; native compilation, iPhone navigation and file lifecycle remain unverified. No simulator, test rerun, paid service or dispatch.


### CV discovery and incident scope
- Base 172b0fa25857ddbe899f5a106045050b7d80ddcd. Create a CV directly from quick access or Career without prerequisites. Portfolio can start in CV mode with the user's selected evidence. Completed learning threads link back to portfolio selection. Existing review and export checks retained.
- Incident notebook adapts the actual questions and saved audit to individual, unknown or shared impact. No remote actions. FR/EN scope copy, existing CV translations. Source review only. No simulator, production dispatch or device validation. Still open: automatic linkage is not implied by a navigation link, incident evidence references, Connect sessions, voice engines, remaining translations and physical acceptance.


### Incident and Workspace evidence
- Base 4a30e639cfaca920449b73a2b352aed1e8c1ee88. Saved incidents and unchanged Workspace audit entries reopen the same proof form and filtered history, using a stable private audit reference. Source equality checked on load and before save. No incident body copied into the proof. Public portfolio/CV reference rendering excludes the audit namespace. Existing lesson initializer and evidence schema retained. Manual evidence only, no grading or automatic certification. Checked call labels, insertion order and export guard in source. Native compilation and device acceptance outstanding.


### B.6 — Connect lifecycle
- Base 6064e9dbb05a52148f9e6aacccd0ab8d4e847125. Live screen now offers in-memory pause/resume with labels for 16 locales. Poll only when visible and active. Cancel manual refresh/pairing on departure and discard invalidated results. Clear pending invitation on background transition. Manual disconnect invalidates readings before Keychain removal, so removal failure blocks in-memory retries and retains removal controls. No server, protocol or authorization changes. Failed removal may still leave a stored key across relaunch. Checked source guards and label count. Actual Windows+iPhone connectivity, Keychain failures and native build remain unverified.


### Learning thread to Second Brain
- Base 96ee40c283e3334fa8c8b40e1668710cfb1ffc21. Saved threads now open the matching live note by URL digest and support explicit capture of the stored summary without requiring today's edition. No language is inferred for archived summaries. Restore the original from the thread if trashed. Shared capture prevents reusing an ID still in trash for briefing, Academy or missions; translated recovery prompt in 16 languages. Existing Workspace schema and manual stage transitions unchanged. Reviewed source and 16 × 28 copy row lengths. iPhone navigation, restore and build checks outstanding.


### E.5 — Academy lesson selection
- Base eaf7163435b6a91391458a3c467bb7189865043e. Saved learning threads at Learn or later can link, change and unlink one lesson by ID, search the localized catalogue and practice bank, reopen the exact Academy destination and access its existing evidence form. No scores, stage transitions or qualifications inferred. Older records decode without an ID. Stale source edits rejected. FR/EN picker labels. Added targeted legacy/round-trip/stale-write XCTest, not executed. Native navigation, remaining locales and device validation outstanding.


### E.5 — Mission and evidence routing
- Base 3f944848e9bfe4833232799cf09e7664219f84bd. From Apply onwards, choose an existing mission or explicitly create one through the normal validated editor. Store only its optional UUID in the local learning thread. Reopen the editor, view the recorded outcome and access mission evidence. Unlink without deleting the mission. Missing references and partial saves are signaled; no duplicate retry after successful creation. No automatic grading or inferred completion. Checked editor signatures, storage guards and source changes. Added targeted legacy, round-trip, stale edit and unlink XCTest, not executed. FR/EN interface additions. Native compilation, account switching and physical navigation remain outstanding.


### E.5 — Portfolio from a completed thread
- Base 6de43d5826d1cd7bf41dfb8cd5221b120c2deb5f. The scoped portfolio includes exact linked mission and lesson evidence only. No implicit selection or changes to the general portfolio draft. Added a targeted XCTest for exact scope, empty scope and ordering. Static source review only, XCTest and device acceptance pending.


### Career — role-specific interview bank
- Base 275b275ab3bf3dec3e085266f3a1fefb436b31f8. Preserve existing four prompt positions and account draft keys. Append three scenarios per role and three for no profile, FR/EN. Question picker and count reflect nonblank responses, never a competency score. Static check of branch source and account cleanup key only. New NativeInterviewBankTests pending Swift execution. Check switching questions and accounts on iPhone before acceptance.


### Encrypted evidence register export and restore
- Base e92beeab009eebb44d5245d40f69189893ee3eca. Optional CryptoKit AES-GCM envelope with separately generated recovery key and explicit confirmation. Restore uses existing size limits, record validation, preview and merge. Plain JSON remains available. Scope is evidence records only, excluding attached files and other modules. Encoding overhead reduces the maximum exportable record set. FR/EN. No key stored in the file or account preferences.
- Static review only. NativeEvidenceEnvelopeTests added, not executed. Verify on device with Files, cancellation, incorrect key, preview, account switching and size limits before release. No final build triggered.


### Encrypted mission backup
- Base 8de33dac8082c565f4cf581f784e6e7a8420b0f7. Missions and evidence now share a recovery form with distinct authenticated formats. Mission restore accepts native mission data only and returns the existing preview for manual confirmation and stale-state checks. Empty lists can restore. Existing JSON actions remain separate. Evidence format unchanged.
- Static scope and routing review only. Added mission round-trip and wrong-scope XCTest, pending execution. Verify cancellation, preview, duplicates and actual Files restore on iPhone. No compilation requested.


### Workspace backup
- Base 41749496061488a5fd121062821d356159e8f985. Optional workspace-specific encrypted envelope for Notes, Studio and Audit entries. Excludes trash and attachment files. Both JSON and encrypted paths share preview, merge and stale-state check. Added workspace round-trip and duplicate XCTest. Static review only. Compilation and device checks pending.


### Incident notebook history
- Base 1e653efb019ea218d832d644d6d3f30146d8b421. Read the current account's Workspace audit group on appearance. Search across title, date and observations within a single record. Open by exact audit ID. After saving, users may start another incident without leaving the notebook. No second data store.
- Static review only. Added NativeAuditSearchTests. Pending Swift and device verification including return after edits, empty and failed reads, account switching and linked evidence.


### Narration interruptions
- Base ce2f82035f8a3ee3422749633ce9398b322be241. Request immediate pause instead of discarding the article on scene inactivity, interruption onset or audio device loss. Stop voice samples. Manual resume only. Failed pause/resume clears stale state, leaving the article stops playback. This does not enable background playback or lock-screen controls.
- Static review of three event subscriptions and view lifecycle only. Physical checks pending for calls, headphones, app switching and audio service reset. No simulator or compilation.


### Opt-in locked screen narration
- Base b19a871a89a13b158c4ea7fb619658b90a405e59. Both iOS app targets merge an audio background mode plist. Article-specific opt-in, playback audio session, now playing title and remote play/pause/toggle/stop handlers with session ownership. Default foreground mode remains. Preview and headset interruption rules preserved.
- Static checks only. Verify built plist, app lock, audio routing, interruption, remote controls and Studio handoff on iPhone before release. No final build dispatched.


### Academy home screen widget
- Base 040f86dd9a7022df93ef02090eaaa01a98d45611. Commercial target embeds an offline WidgetKit extension (medium and large). Daily question, local 18:00 answer, three days scheduled. Existing bilingual practice pack only. No account data, network or app group. Verified 175 distinct matching FR/EN IDs, required text and rotation coverage. Manual build workflow assigns 70 on this candidate and checks executable, bundled pack and matching extension version. No dispatch.
- Pending Xcode project generation, archive, signing and iPhone checks including refresh timing, accessibility and clipping. No Live Activity or lesson-specific deep link included.


### Open the daily widget question
- Base aa315961f40311f00c6bb5a18aaf242bee3fe56f. Public app only registers a practice URL and retains the audio mode. Widget emits the local lesson ID. Route accepts canonical four-digit known practice questions, presents the existing Academy detail under mainTabs after account entry and setup. Existing scene lock covers sheets. No account data or writes in URL processing.
- Checked all 175 pack IDs against URL shape. Added focused route tests, not run. Verify cold launch, account changes, lock screen, locale, dismissal and actual device tap before release.


### Optional Academy session Live Activity
- Base 51073853664c9fce5fd4c03a0c11c9d5d19ea7c8. Public target only, iOS 16.2+. Explicit toolbar action to request or stop local activity. Only answered count, total and language flag shared. Lock Screen and Dynamic Island presentations use the same source definition. No remote push token. Stop when leaving session controls, stale after an hour.
- Static review of target wiring and data fields. Device validation pending for availability, dismissal, toolbar overflow, app lock, session completion/restart and rapid answers. No build or simulator run.


### Connect — optional local invitation presence
- Base 004655644012caf3b9635955c4eeeb9178fe2714. Explicit, 15-second iOS Bonjour browse for _vekaid-pair._tcp. No endpoint is used to authorize or open a connection. Existing QR and Tailscale checks remain. Windows troubleshooting option requests an announcement only during a valid invitation using Apple-signed Bonjour/dns-sd.exe if installed. No token, invite link or TXT data passed. Normal clear/expiry/exit stops the child. Local network peers can see advertised host presence.
- PowerShell parser accepted new function block. Not tested on LAN. Companion download remains pinned to the existing release without this optional feature. Requires updated companion packaging, availability check of the signed tool, actual iPhone permission and timeout testing. No app build.


### Windows companion candidate 1.2 RC
- Separate unsigned candidate ZIP from seven launcher and runtime files. Existing stable archive preserved. Optional brand bitmap omitted. Verified ZIP CRC, exact entry list, Python AST, PowerShell syntax after BOM decoding, local Git blob identity and SHA-256 706dda6469569aaf700038c93b7022f11f88e6536829bd19a2db3750e667a06f. No execution of companion, LAN test or signing.


### Archive reference correction
- Initial tree stored a 40-byte text identifier. Replace it with actual binary blob 32bf49760ba56b29493e9fe0ceda2685e00a2935 before switching any app links.


### Windows guide
- Candidate app download and help pinned to 9a6dad6b7835e9a98ea597c8985e2bec0a070519. ZIP blob verified on branch. No simulator, dispatch or production release. Physical PC/iPhone pairing still pending.


### External defensive exercises
- Base 5de9511740fbbd98c92005174f16b9f452b56b69. Academy now links to Jigsaw's phishing recognition quiz and a Cybermalveillance.gouv.fr PDF, with fictional-data instructions and manual evidence recording using the public source as reference. No tracking or automatic grade. These two exercises do not cover the full practical lab requirement.
- Source routes checked. External navigation and evidence acceptance on device pending.


### Offline support ticket exercise
- Base 416f091740815fb1fe1df78c5d1156b6163e66b5. Six fictitious fields, local preview, separate feedback for disclosures and unnecessary removals, retry and explicit manual evidence after a correct selection. No network or automatic credentials. FR/EN.
- Added exhaustive 64-combination XCTest, pending execution and iPhone validation. Static wiring reviewed.


### Studio local speech controls
- Base e76a57450f1f2d56f9adaa979909f849c92bfc68. Select any installed Apple narration locale independently of UI language. Default follows app language. Shared voice, pitch and rate construction for preview and export. Reset and unavailable voice state. Recording and transcription block new narration. No model download, billing, change to transcription locale or minimum OS.
- Static review verified both call sites. Playback and exported audio fidelity remain unverified. Separate neural experiment not merged.


### Persist Studio narration controls
- Base 00562a310c9981da744d38f1b64bfc221e0864a6. Account-specific Codable settings for locale, voice, rate and pitch, with personal key cleanup. Existing text drafts unchanged. Validate ranges and installed voices on restore. Changing the picker clears voice selection without clearing it during restoration.
- Static review only. Added focused XCTest, pending execution and device testing across accounts and missing voice packs.


### Build number consistency and widget archive checks
- Base 06028254bd2575f73d9aadcaf1e973bdec4d7f79. Reuse the build step's device_version via GITHUB_ENV instead of recomputing a divergent expected version. Check the packaged WidgetKit extension, identifier, versions, binary presence, audio/Live Activities keys, practice URL registration and bilingual question pack before accepting an IPA.
- Local in-memory ZIP fixtures 3/3: matching release accepted, wrong widget build rejected, missing URL scheme rejected. No iOS compilation, simulator, real IPA acceptance or workflow dispatch. Swift toolchain unavailable on this Windows host.


### Career — prepare a targeted application
- Base da7ba0ff54f3e1c82f19f547637663076fbb063f. Portfolio selection opens an ephemeral role/company worksheet. Each selected record prompts a requirement and a user-written example. Report includes only user-written fields, with exact preview and explicit review reset after edits. No auto-send, no CV mutation or raw evidence export.
- Added targeted XCTest for selection boundaries and missing fields. Static checks only. Physical share sheet and navigation pending.


### Career — local application draft
- Base 033b97dc70fa59ec834cdf56e200e2b61b101c92. One optional application draft per account in general portfolio. Save with confirmation, resume if all evidence IDs are present, explicit deletion. No raw proof, credentials or sharing approval serialized. Existing scoped thread selection stays independent. Static review, targeted XCTest added but not executed. iPhone acceptance pending.
- Coordination with deepseek/native-p0-voice-20261229: separate ownership, preserve both log entries on future integration.


### Selected integration from DeepSeek 6e0f47fcf9f5aa320923a178ecd96ceecbae3480
- Base da0fd65ed6f8be70603c62595a5698058a4ab93a. Reused six exact source and test blobs for Firebase pending verification recovery, link validation, narration completion, UTF-16 checks and background labels. Common parent 033b97dc70fa59ec834cdf56e200e2b61b101c92. No changes on DeepSeek branch. Source report follows, describing that branch only.

### DeepSeek targeted fixes — 30 December 2026
- Branch `deepseek/native-p0-voice-20261229`, based on the current build 70 candidate head `033b97d` (which already includes the E.2 attachments work and the expanded natural narration; those existing modules were left intact and not duplicated).
- Email verification (P0): `NativeEmailAuth.signUp` now returns a `SignUpOutcome` that preserves the created Firebase session when the first `sendOobCode` fails. `NativeAccountSession.signUpWithEmail` keeps `pendingVerification` and `verificationAddress`, reports the failure, and leaves the resend cooldown unset so the person can retry immediately instead of retrying sign-up and hitting `EMAIL_EXISTS`. `applyVerificationLink` now uses a pure `verificationCode(from:)` validator accepting case-insensitive scheme/host and explicit HTTPS port 443, rejecting duplicate/conflicting `apiKey` parameters and bare keys, and maps `EXPIRED_OOB_CODE` / `INVALID_OOB_CODE` to `.notVerified`.
- Briefing narration (P0): completed playback now ends at progress 1 instead of resetting to 0 (explicit stop still resets); negative UTF-16 delegate locations/lengths are ignored. Background-playback toggle and unavailable-audio labels are now present for all 16 supported languages instead of French/English only. Existing block queue, per-article-language sentence tokenizer, canonical IDs, rate/voice selection, pause/resume, interruption handling and lock-screen controls were preserved.
- Onboarding (P0): in the seven-step personal setup, Back on step 1 during initial setup no longer calls `complete()` and silently skips the remaining questions; it is hidden and disabled, leaving Skip as the explicit exit. Clearing the optional name now clears the stored local profile (the format does not allow an empty alias) instead of silently keeping the previous alias while the field looks empty.
- Verification performed: all 253 Swift files under `ios-native` parsed with `swiftc -parse` (0 failure). Pure Linux Swift harnesses built and passed for the new email sign-up/link logic (`EMAIL_PURE_OK`) and the narration block/copy helpers (`VOICE_PURE_OK`). `git diff --check` clean. The new/updated XCTest cases were not executed because no iOS test runner/Xcode is available.
- Not verified / remaining: no iOS SwiftUI/AVFoundation compilation, simulator, device, or IPA run; real Firebase delivery and pasted-link acceptance on iPhone remain untested. Voice naturalness, background/lock-screen audio, highlighting, onboarding UI/gesture behavior and the non-French/English onboarding copy (still FR/EN only) require physical validation or further localization. Face ID/lock code was reviewed but not changed; no reproducible code defect was established locally. E.2 attachments and other build 70 modules already present were not modified by this pass. No merge, no paid service, no dependency change, no CI dispatch.

### Candidate scope after selection
- NativeOnboardingView.swift excluded: clearing profileData to remove an alias would also delete the independent focus field. Keep that correction on the DeepSeek track pending preservation of focus. These source checks do not certify Firebase delivery, iPhone behavior or compilation.


### Finish selective onboarding integration from 6e0f47fcf9f5aa320923a178ecd96ceecbae3480
- Base 424ab130afd1e9a4d4841f3a9746e052c034fc2c. Adopt DeepSeek's first-step Back behavior. Reconcile alias deletion against the independent local profile focus field. Allow a nonempty goal without a nickname, clear storage only when both are empty, avoid rewriting invalid profiles and use the generic greeting for a blank alias. No modifications to DeepSeek's branch.
- Added NativeAliasUpdateTests for removing and replacing the alias, empty state and unreadable data. Static review only. Swift/iPhone validation pending, including edit mode, Skip, Back and profile persistence.

### DeepSeek five-commit integration
- Candidate 562fdf6b4eeb9c7f57540c4e4011f340e200ef9d plus DeepSeek 18d4ab9a86bb8ef2b244e8010ee36522aaf97041, incremental baseline 6e0f47fcf9f5aa320923a178ecd96ceecbae3480. Prior email and speech work already included. Compared Git blobs across all paths. Only NativeOnboardingView.swift diverged from the incremental base on both sides. Retained candidate alias/focus storage and blank greeting alongside localized setup and accessibility. Other 13 incoming blobs used unchanged. DeepSeek status describes its branch before this integration.
- Firebase templates remain drafts. No production settings, simulator, build or paid service invoked. SwiftUI build, new XCTest and iPhone acceptance pending.


### Account deletion inventory guard
- Merge 652602b787040c097f1a4012588a3d601b11d5f1 verified with both parent SHAs, all 13 unmodified incoming blobs, reconciled onboarding, retained project register and zero unrelated file changes.
- Stop local deletion before clearing preferences if listing the support root fails. Ignore files and symbolic links in that inventory. Added an isolated regression case for invalid root and preservation of account/preferences. Swift and physical validation outstanding. No production service or CI run requested.


### Image Studio — expanded native editing (30 December 2026)
- Source commit `a0248ee9e38b0e3893728bc017a7ae3fd27a72bd`: four centered crop aspect ratios plus original, 90° rotation, four adjustable look presets, separate contrast control, original/edited comparison, visible output dimensions, explicit JPEG quality or PNG export. Existing bounded local image import and prior controls remain. Changed editing settings invalidate the previously displayed export so stale output is not presented as current. No generated assets, new dependency, remote service, expense, or change to DeepSeek-assigned Connect files.
- Evidence: source readback matches submitted code exactly; targeted code review and `git diff --no-index --check` produced no whitespace diagnostics. No Swift compiler installed in this session; no iPhone execution. These are factual scope limits, not pending validation tasks. Follow Windows/WSL-only policy above; no old tests rerun. Actual production remains unchanged.


### DeepSeek lot 2 — selected integration, sublots 1–4 (30 December 2026)
- Base candidate `edf7a587635f06be6411c11f68c4677d9aa0cf89`; immutable reviewed DeepSeek snapshot `c12408da5569330210d37d9bb7500732735eef8e` relative to `750d612ac0162523dc1a72e1b4e45555061526e6`. All fourteen incoming Swift source/test paths had identical candidate/base blob identities or were absent on both. Retain the candidate Image Studio enhancements and permanent Windows/WSL acceptance policy. Adopt the seven-step localized counter/accessibility fixes, strict registry/recovery, briefing 24-key × 16-language table, draft version protection/orphan recovery and portfolio export filtering. The briefing table is not yet connected to all views.
- Integration reconciliation: reject an existing account registry with a non-Data preference rather than treating it as absent; propagate its read failure before account opening; capture/revalidate draft account path; conservatively omit literal addresses and common private host suffixes from exports. Syntactic filtering is not DNS certification. Added focused source-only regression cases. No execution of old tests. DeepSeek reports targeted parse and diff checks and BRIEF_COPY_OK for its original snapshot; integration source review and GitHub readback are separate evidence. No simulator, spending or production change. Later DeepSeek sublots remain on its branch.

### DeepSeek lot 2 — selected integration, sublots 5–6 (30 December 2026)
- Base candidate `1b26a9cf567338983a0d31b82034301831fd6f7b`; incoming immutable snapshot `2b5366a3de6d33b2aee1ce1ffebb667f1c7e0c1f`, incremental baseline `c12408da5569330210d37d9bb7500732735eef8e`. Eleven incoming Swift source/test paths matched the candidate/base blobs or were absent on both. Adopted scoped mission/workspace imports, encrypted backup size reporting and secret clearing, network freshness limits, duplicate article rejection, cache retrieval/publication dates, and source-grounded study questions. Ten source/test blobs retained exactly; encrypted backup adds a restore generation guard so late async completions after dismissal cannot open a preview or update status. No old tests executed. DeepSeek reports its own targeted parse, diff checks and BRIEFING_LOT6_OK; candidate integration reviewed statically. The partial-edition counts are data model support, not proof of 15 Dot articles or revised feed UI. No production, Guardian/Harness, simulator, spend or IPA dispatch.

### Video Studio — per-clip trim and audio controls
- Base candidate `1edb3d8ae15b27d6531c3e65939b2557b3ebd86b`. Existing six-clip local assembly now supports independent start/end sliders, minimum selected duration, reset, per-clip mute and total timeline duration. Export uses the selected source time range and intersects original audio against it; muted clips preserve video timeline position. Empty audio track omitted. Prior geometry/orientation and memory bounds retained; changing settings removes stale preview/export. No new model, dependency, upload or spending. Source review and new diff check clean; independent Python model covered 125 trim boundary combinations (not a Swift runtime test). No Swift compiler available in this session; no iPhone execution. Existing FR/EN copy style. No production or unrelated changes.

### DeepSeek lot 2 — selected integration, sublot 7 (30 December 2026)
- Base candidate `72ee9fee7caa6f38d8a67633f295b34b6922fa06`; incoming immutable snapshot `945197d205556e66a01a648466984bafd8956840` relative to `2b5366a3de6d33b2aee1ce1ffebb667f1c7e0c1f`. All five Swift paths matched the incremental base or were absent on both. Adopt calendar-based review/date filters, account-bound learning threads/search history, and link validation. Reconciliation: preserve links to restorable trash records instead of permanently losing them on reload, use structural unordered node pairs, keep unreadable link preferences untouched, constrain stale link actions, search queries/history and asynchronous result generations to the original account, invalidate the old activity display/export on account change. Four reconciled Swift files and one exact incoming blob; added a source case for retained links during trash. New diff checks clean; Python verified the new date fixture only. DeepSeek reports SECOND_BRAIN_LOT7_OK and targeted parse for its snapshot, not for reconciliation. No old tests executed, production or other missions changed.

### Voice Studio — trim, audition and local M4A output
- Base candidate `b9dc7819d8f8f5dce02a9dafe9744420dbd5502d`. Existing voice workspace now accepts imported audio, microphone recordings and its generated CAF narration as an editable source, reads duration and track availability, provides bounded start/end controls, selected-duration display and range audition with AVPlayer, exports selected audio as M4A using AVAssetExportSession, and permits cancellation. Export changes invalidate stale trim output; detached duration and export completion are checked against active account and generation. Existing local speech transcription and narration controls remain unchanged. Image, video and voice workflow guidance now points to the built-in tools first and explains the separation between real creation and mission tracking. Source review and new diff check clean; independent Python range-bound model covered 125 combinations (not native execution). No paid API, new dependency, production change or old tests executed. FR/EN copy follows current Studio. No iPhone execution; this does not certify playback quality or integrate the separate neural engine.

### Voice Studio — compare installed voices and cancel rendering safely
- Base candidate `ddf3df31c07a0b3f83d826c7f131e2707a981298`. Show the actual selected voice quality (standard/enhanced/premium), same-script short sample for manual comparisons, pause imported audio before narration, cancel local CAF rendering on explicit action or leaving the active scene, and reject late results by generation and account. A serialized writer lock prevents callbacks from touching a new generation or a closed file. Script and voice setting edits invalidate stale narration exports but keep an explicitly selected editing source. Source wiring assertions and new diff check clean, no old tests executed. FR/EN copy, no actual acoustic measurement or new neural engine. Reviewed public Pocket TTS documentation (multilingual) and FluidAudio repository: the pre-existing neural experiment remains isolated because its pinned package raises minimum iOS from 16 to 17; do not silently change the standard deployment target. No model download, paid API, Guardian/Harness or production changes.


### Home — goal-led editorial hierarchy (30 December 2026)
- Base candidate `3dcb4755567e6f402d13486c7a68037d1370ee0c`. Panel compatibility commit `dbf451dc04d8886d0ab834d220bbe9c3788fb2c9`; Home wiring commit `5128561b0aefa7b7d44a0563844abc31fcc89efd`. An explicit learning, career, project or watch goal now controls the lead editorial action and asset; learning with an explicit cybersecurity interest opens the existing Academy security path. When no goal is selected the role-specific lead remains, with architecture imagery instead of reusing the city for cybersecurity. Other role tools and suggestions remain reachable; suppress the repeated panel primary action when its equivalent is already presented above. City and keyboard cards become compact when their imagery is already used by the lead. Existing approved assets and visual identity only, no new photography; FR/EN copy follows the existing view. The accessibility identifier for a suppressed redundant button is intentionally absent; the remaining action is available on Home.
- Evidence: source review, two clean new diff whitespace checks, HOME_SOURCE_WIRING_OK source assertions, exact GitHub source readback for both files. This is not a native execution or visual device assessment. No old tests, paid service, production change, IPA dispatch or Guardian/Harness changes.


### DeepSeek lot 2 — selected integration, sublot 8 (30 December 2026)
- Candidate base `ef4e2ddc2df875b428525892e83a2747e41d8f45`; reviewed incoming snapshot `9d3813732704f20d62a46ca8477845ed98c70415` (code `720fe43`), incremental baseline `945197d205556e66a01a648466984bafd8956840`. All seven Swift paths matched the baseline or were absent on both. Adopt ordered Academy checkpoint restoration, one time/level session sizing contract, stable references for new exercises and explicit declarative evidence review labels. Four exact incoming blobs and three reconciled paths.
- Reconciliation preserves existing proof history for both legacy locale-specific source URLs without rewriting records or invalidating review fingerprints; corrects the mutable restored session fixture. DeepSeek reports ACADEMY_LOT8_OK, targeted parse and diff checks for its snapshot, not for reconciliation. Independent new diff checks and LOT8_RECONCILIATION_SOURCE_OK passed; no old tests executed. No production, Guardian/Harness, spending or workflow dispatch.


### Briefing UI — connect localized copy and distinguish Dot's coverage (30 December 2026)
- Base candidate `3f6eb9d3c3161be3ff15f8a6394974ea4f5cbc43`. Connect 23 of the 24 existing DeepSeek briefing-copy keys in the live view/detail, removing the remaining unreachable "no priority topics" message since the priority control ranks rather than hides. The existing model's verified count and partial-edition flag now drive the overall count. Show the real number of Dot-attributed articles separately from total coverage, independent of category/search filtering, with a transparent partial indicator below 15. Unread count follows the selected feed; publication date and edition retrieval date remain distinct. Add one retrieval-label helper covering the same 16 locales, with English fallback. This does not claim all translations were reviewed by a native speaker or that Dot has delivered 15 actual stories.
- Evidence: source review, BRIEFING_VIEW_WIRING_OK source assertions, including exact locale-key parity, new whitespace checks clean. No previous test rerun, no workflow or production publication, no spending. No local Swift compiler or native execution in this remote session. The Dot publication pipeline and source diversity remain separate from this UI display.

### Studio local script generation — cancellation and scope guard (30 December 2026)
- Base candidate `4cb32955fe9405cc2f94337aa0f4d90b76a17d25`. Retain existing optional Apple Foundation Models on-device generation and manual fallback. Add explicit Cancel suggestion, cancel and clear suggestions when the edited script changes or the view/background state changes; invalidate a previously exported script when modified. Capture the original draft and account scope plus generation ID. A late successful or failed operation may update UI only for the same visible active draft and account; an old generation cannot reset the next one's state. No new provider, credentials, dependency, model download, or cost.
- Source review, new whitespace diff check, STUDIO_SCRIPT_GENERATION_GUARD_OK source assertions; no old tests executed, native generation not executed. No production, Guardian/Harness or CI dispatch.


### Studio video — editable captions and clip-relative timing (30 December 2026)
- Base candidate `2e03a4d5bf47cafd4a68bb181db1a506274893e3`; source commit `32d64b35b4e9942cb368e8d0c54f53ad6a353ed5`. Separate video trim from caption timing, allow playback-position start, editing and deletion without rebuilding the list, show caption text at current playback, and export a separate SRT for either original timeline or the selected clip with intersecting cues cropped/rebased to zero. Explicitly disclose that MP4 export does not burn in captions. Existing storyboard and multi-clip assembly remain intact. Disable conflicting controls during video export, cancel on departure/background, reject late output by generation/account, and discard incomplete files. FR/EN follows existing Studio.
- Evidence: source review, STUDIO_CAPTION_SOURCE_OK checks (including new changed-line whitespace), STUDIO_CAPTION_CLIP_MODEL_OK independent Python model (225 valid range combinations), exact GitHub source readback. No Swift execution in this desktop session (WSL permission denied); no simulator, old tests, Xcode, Guardian/Harness, DeepSeek-assigned paths, paid service, or release dispatch. No claim of iPhone rendering or MP4 caption embedding.


### Studio Voice — on-device transcription language and manual review (30 December 2026)
- Base `8c5694774cf8fea107757645ea398031f2da9259`; source commit `73a901b940d264974f14f4f8bec37d89dd7a4625`. Select transcription locale independently of voice output; automatic choice resolves the app language against the recognized locale catalogue rather than forcing FR/EN. Always require on-device recognition plus availability before starting; no cloud fallback. Final transcript is a private review preview, never automatically appended or silently truncated. Explicit append preserves current draft and refuses overflow, discard clears preview, new source/locale, departure and inactive scene invalidate recognition. Authorization/completion revalidate account, source, visibility, active scene and generation. FR/EN Studio interface follows existing copy; actual supported speech locales and offline packs depend on device.
- Evidence: STUDIO_LOCAL_TRANSCRIPT_REVIEW_SOURCE_OK targeted source assertions and changed-line whitespace review; exact GitHub source readback. Swift execution unavailable in current desktop session; no iPhone, simulator, prior tests, paid service, production, Guardian/Harness or DeepSeek paths changed.


### Home Screen — public daily international briefing widget (30 December 2026)
- Base `8020d86f117821a18820005678a286a745faeefb`; source snapshot `9908921d04078253657ca4dafcae188b44499ad3`. Existing Academy extension now includes a distinct medium/large VEKAID Briefing widget. It reuses the app's public edition model, bounded redirect-denying transport, freshness validation and last-good repository; extension reads its own bundled pinned edition and independent cache (no new App Group, account data, credentials, or background entitlement). Show edition date, actual total out of 15, Dot attribution count, lead headline, origin and language, plus summary at large size. Never promote stale entries to today; schedule a stale entry at freshness expiration and request bounded periodic refresh (WidgetKit controls real schedule, not a guaranteed morning notification). Graphite/titanium design. Exact public URL opens existing Home briefing route without bypassing account entry/onboarding/lock. Academy daily widget and Live Activity retained.
- Evidence: source review, BRIEFING_WIDGET_TARGET_WIRING_OK (Python plist parsing and YAML source assertions; PyYAML not installed and not added), verified pinned pack blob `0a195712e37541bf4450ef6bd5987aba54efd9eb` with 15 items, exact GitHub readback of five paths. Swift/Xcode/iPhone not executed; native layout, scheduling, and deep-link persistence through an account switch are unverified. No old tests, Guardian/Harness, paid service or publication changes.
- Separately observed live publication status: [run 52766923265](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52766923265) recorded failure on 30 December at 14:15:01 UTC. Research succeeded; translation job [163321912110](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52766923265/job/163321912110) failed on Vietnamese technical identifier preservation (translate-news.py line 261), other matrix jobs were cancelled and publication skipped. Actual live edition remained generated 29 December 10:09:45 UTC with 15 items, 15 Dot, blob `0a195712e37541bf4450ef6bd5987aba54efd9eb`. The widget and app must disclose old edition status; this diagnosis is not a recovered publication. No weakened checks, retry or production branch edit.
