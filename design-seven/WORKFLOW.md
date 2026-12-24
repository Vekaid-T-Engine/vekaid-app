# Seven-level design workflow — VEKAID pilot
The 24 Dec 2026 @janustiu video shows levels: prompt, references, design skills (Impeccable shown), design Markdown, motion/component libraries, MCP using the actual design, design review. This workflow adapts it to native iOS rather than a web stack.

| Level | Reusable deliverable | Current pilot evidence / gate |
|---|---|---|
| 1 | User problem, product brief, scope and constraints | Existing product docs and owner requirements; preserve guest mode, commercial intent, no added cost |
| 2 | References mapped to decisions | Native interaction document references 26 mobile apps; e.g. Things 3/Structured task state, Brilliant/Duolingo learning feedback, NetNewsWire/Apple News source hierarchy. Validate current screenshots/flows rather than copy |
| 3 | UX skills/rules | DESIGN.md + HIG matrix: hierarchy, disclosure, accessibility, states, interaction; native rather than web |
| 4 | Design contract | DESIGN.md candidate ready for owner review; canonical token source stays in Swift |
| 5 | Component and motion specs | DESIGN.md and prototype.html supply a limited interaction experiment; live native motion review pending |
| 6 | Approved wireframes → clickable high-fidelity design → implementation handoff | Prototype.html covers a limited five-tab flow, not a Figma file, not all 45 mockups, not native. Owner can use Figma Starter on Windows; export frames/measurements or share exact accessible design URL; direct design MCP only if accessible and free. No paid integration required; manual handoff supported |
| 7 | Design review with measured evidence | REVIEW.md; independent pilot review of prototype versus contract; separate native run and real iPhone validation still required |

## Owner exercise (Windows)
1. Open a free Figma Starter account on the existing computer, create project VEKAID and one design file. Do not select an upgrade or enter payment details.
2. Create pages or sections for flows, components, screens and prototype (use sections if page limit). Create a portrait iPhone frame using an available device preset; choose Auto Layout for groups.
3. Rebuild the Home → New mission → Save / Cancel → Work → Complete / Undo path first. Use components and variants for buttons and state. Duplicate frames to represent each state; link in Prototype mode.
4. Test with Present: identify the next action, cancel and repeat, return to tabs. Send the link (view access only or exported screenshots with dimensions) and short screen recording. No credentials. For the other screens, reuse approved static mockups rather than recreate references.
5. On iPhone, install the exact matching IPA through the existing method and capture the native journey. Report what felt flat, slow or confusing by action rather than photo appearance. Test accessibility settings separately.

## Assistant
Consolidate references, flows, component/motion specs, prototype experiments, handoff mapping, implementation and targeted audit; compare exact build evidence. Never rerun already-valid tests unless the affected code invalidates them. No paid API or subscription; no CI trigger solely for design docs. Per-release evidence and owner UX decision remain distinct.
