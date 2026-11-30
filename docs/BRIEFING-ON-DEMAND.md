# Veille mondiale à la demande

The "Actualiser la veille mondiale" button (Veille module, directly under the edition date) starts a **real** international search, verification, translation and publication. It is free and keeps no token or secret in the app.

## How it works

```
VEKAID button ──opens──▶ GitHub "new issue" form, prefilled "[veille] Actualiser la veille mondiale"
                         (the owner taps "Create": GitHub authenticates them)
                              │ issues: opened
                              ▼
  .github/workflows/briefing-refresh.yml  (GitHub Actions, free for this public repository)
   Demande reçue ─▶ Recherche et vérification ─▶ Traduction (15 locales) ─▶ Publication ─▶ Résultat
   owner + title    research-sources              translate-news.py           validate-edition   comment + close
   cooldown 20 min  verify-sources                (argostranslate, offline)    publish-edition    the issue
                              │
                              ▼
   branch `briefing-live`: daily-briefing.json + refresh-status.json  (data only; main untouched)
                              ▲
   VEKAID reads the run/job/step status (public Actions API) and then the new edition
   (public contents API), validates it, stores it in IndexedDB and re-renders the Veille module
   without reloading the page.
```

### Sources (primary, free)
- **CISA Known Exploited Vulnerabilities** (cisa.gov; official GitHub mirror `cisagov/kev-data` as fallback): vulnerabilities whose exploitation is confirmed.
- **GitHub Advisory Database** (reviewed advisories, critical/high), read with the workflow's `GITHUB_TOKEN`.
- Domains: Cybersécurité, IA, Cloud, DevSecOps, Infrastructures and Informatique are classified from the vendor/product/package of each record. At most 2 items per domain and 5 per edition.

### Verification
- Window: records published in the last 96 h; a KEV entry's primary link is the vendor advisory (falling back to the NVD page); a GitHub advisory links to its own page.
- Each link is fetched (HEAD/GET); an item without a reachable primary link is dropped.
- No identifier or source URL already published (Pages or live edition) is repeated.
- Validation before publication: structure, https, unique URLs, dates, 6 pedagogical sections, identifiers, 15 complete translations, no HTML entity left by machine translation.

### Pedagogical content
Six sections per item: context, technical terms (CVE/KEV/GHSA/CWE/CVSS), global and business impact, a professional example, prevention and actions, and a takeaway. Every sentence is built from a field of the source record or from the CWE glossary entry (`scripts/briefing-glossary.cjs`) for a weakness the source itself lists. The official English description is quoted and labelled as such. Nothing is inferred.

## Real states shown in the app
| App label | Source of truth |
|---|---|
| Confirmez la demande sur GitHub (onglet ouvert). | no run yet since the click |
| Demande reçue | run `queued` |
| Recherche internationale en cours | job "Recherche et vérification", step `research-sources` |
| Vérification des sources | step `verify-sources` |
| Traduction en cours | a "Traduction (…)" job running |
| Publication | job "Publication" running |
| Nouvelle édition publiée | `refresh-status.json` outcome `published` for this run |
| Aucune nouvelle information vérifiée… | outcome `no-new-items` |
| Demande refusée : une recherche récente a déjà abouti. | research job skipped by the cooldown |
| Échec : la dernière édition valide est conservée. | run failed, or outcome `failed` |
| Suivi limité par GitHub… / Suivi interrompu… | API rate limit (60 requests/h per IP) / network error |
| Aucune demande reçue sur GitHub. | no run 15 min after the click |

## Safeguards
- Only issues opened by the repository owner (`author_association == OWNER`) and titled `[veille] …` start a search. Issue text is never interpolated into shell commands.
- One search at a time (`concurrency`), a 20-minute cooldown after a completed search, and a disabled button while a search is tracked. Actions minutes are free for public repositories; no paid API is called.
- If research, translation or validation fails, nothing is published and the last valid edition stays in place, both on the branch and in the app.
- The daily publication on `main` (the 7 h automation, run outside this repository) is not modified. The app always shows the newest valid edition of the two sources.

## Limits (honest)
- **One confirmation tap on GitHub is required.** A true one-tap trigger needs a server that holds a token. That would mean a new external service and account (for example a free Cloudflare Worker with a fine-grained token stored as a secret). It is the owner's decision and is not done here.
- The sources are security-centric: AI, cloud and DevSecOps news appears as advisories affecting those ecosystems, not as general industry news. No free primary feed of general news with a stable licence was available without a paid API.
- Machine translation (argostranslate) quality varies by language; the French text is the reference.
- Tracking uses the unauthenticated GitHub API (60 requests/h per IP). Under the limit the app says so and retries.

## Operations
- Manual run: Actions → "Veille mondiale à la demande" → Run workflow.
- Rollback: revert the PR that added the button; delete the `briefing-live` branch to stop serving on-demand editions (the Pages edition remains).
- Tests: `node --test tests/briefing-engine.test.cjs` (engine, real KEV fixtures) and `node tests/briefing-refresh.cjs` (button, scripted GitHub API: every state, failure, rate limit, outage, double click, no reload).
