# VEKAID Security

## Current security model

VEKAID is a client-side PWA hosted on GitHub Pages. It has no application backend and no server-side user database.

### Protected by design
- HTTPS delivery through GitHub Pages.
- No production API keys are stored in the public frontend.
- No `eval()` is allowed by the Quality Gate.
- External links opened in a new tab must use `noopener`.
- A versioned Service Worker limits stale-cache regressions.
- Personal runtime data should remain local in IndexedDB/localStorage and must not be committed to GitHub.
- The public repository must contain application code, not personal secrets.

### Current limitations
- The legacy HTML still contains substantial inline CSS; its JavaScript now lives in `shell/*.js`.
- The CSP forbids inline scripts (`script-src 'self'`, enforced by the Quality Gate since 2026-11-30); it still permits inline styles (`style-src 'unsafe-inline'`), which remains a transitional exception.
- A meta CSP cannot set `frame-ancestors`; GitHub Pages does not allow custom headers, so clickjacking protection by header is not available.
- Browser storage is not encrypted at rest by VEKAID.
- There is no user authentication layer because VEKAID is currently a personal single-user PWA.
- No formal third-party penetration test has been performed.

## On-demand briefing gateway (2026-11-30)
- The app holds no token. The "Actualiser la veille mondiale" button opens a prefilled GitHub issue; GitHub authenticates the owner.
- `briefing-refresh.yml` runs only for issues opened by the repository owner (`author_association == OWNER`) titled `[veille]`. Issue text is never interpolated into commands. Permissions are per job (contents: write only to publish to the `briefing-live` data branch; issues: write only to comment and close).
- Concurrency 1, a 20-minute cooldown, validation before publication, and the last valid edition kept on failure. See docs/BRIEFING-ON-DEMAND.md.

## External model cost guard (video 10, candidate branch)
- The NVIDIA candidate-only briefing pilot is manual, main-only, initial-attempt-only and disabled unless both a repository verification flag and a per-run confirmation are present. No automatic push trigger. The flag is not billing evidence by itself.
- Never enable a metered provider without verifying a provider-side guarantee of no charge. If none exists or verification is stale, leave the flag unset. A request cap does not guarantee a monetary cap.
- The ordinary briefing and local Ollama pathways stay independent. See [API cost guard](docs/API-COST-GUARD-VIDEO-10.md).

## Security rules

Never commit:
- API keys
- OAuth tokens
- passwords
- private keys
- session cookies
- personal confidential documents

Any future connector requiring authentication must keep credentials outside the public frontend.

## Release requirements

Every main-branch change must pass the GitHub Actions **VEKAID Quality Gate** before being considered release-ready.

## Expanded security review (2026-11-25)
For each control record applicable / not applicable with reason / unverified / tested / remediated, evidence and residual risk.
37. Vulnerable dependencies: inventory and audit.
38. Malicious packages: provenance, pinned versions, review install scripts.
39. Prompt injection: treat external content as untrusted data.
40. Unpermissioned AI access: least privilege, approval for sensitive actions.
41. Excessive DB permissions: server-side least privilege if introduced.
42. Missing audit logs: useful events without secrets.
43. No monitoring: risk-based alerts, no invented telemetry.
44. No backups/restore: test export, restore and migrations.
45. Exposed dashboards: never publish private data or admin interfaces.
46. Missing headers: verify actual HTTP headers; meta CSP is not equivalent.
47. Insecure cookies: Secure, HttpOnly, SameSite where applicable.
48. Unencrypted data: HTTPS and appropriate at-rest protection; browser storage is not a vault.
49. Poor tenant isolation: server-side authorization if multi-user.
50. Unreviewed code: independent review and tests.
51. Mass assignment: explicit field allowlists.
52. Command injection: avoid shell execution and validate arguments.
53. Insecure deserialization: bounded JSON, schema and validation.
54. Misconfigured OAuth: PKCE, state, strict redirects, no frontend secrets.
Also review XSS, CSRF, SSRF, CORS, sessions, file imports, secrets and access controls. Backend-specific checks are conditional, not automatically passed. No claim of full security or penetration test.
