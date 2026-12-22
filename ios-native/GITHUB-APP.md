# VEKAID GitHub App — read-only access to the repositories each user chooses

Owner authorization of 7 December 2026: a GitHub App, read-only, minimal permissions, no write
permission, each user selects their repositories, no private key in the IPA, public code or journals.

Code: `Sources/VEKAIDNative/GitHubAppAccess.swift` (protocol, validation), `GitHubAppKeychain.swift`,
`GitHubAppView.swift`, `GitHubAppCopy.swift` (16 languages). Tests: `Tests/VEKAIDNativeTests/GitHubAppAccessTests.swift`.

**Status: implemented, dormant.** The entry point "My GitHub repositories" (Work → quick access) exists
only in a build whose Info.plist carries both `VEKAIDGitHubAppClientID` and `VEKAIDGitHubAppSlug`.
No such app is registered yet, so no current build shows it: there is no button that cannot work.

## 1. What the user gets

1. Work → **My GitHub repositories** → *Sign in with GitHub*: GitHub's Device Flow (a code to enter on github.com).
2. *Choose my repositories on GitHub*: GitHub's own installation page, where **the user** picks "Only select
   repositories" (or all). VEKAID never chooses and never sees anything else.
3. The list of their selected repositories (private/public, language), and per repository the open pull
   requests and issues.
4. **Create a mission** from an issue or pull request: a local mission in Work, with the repository, number
   and link as context. Nothing is written to GitHub.
5. *Change selection* (github.com/settings/installations), *Sign out on this device* (deletes the tokens from
   the Keychain), *Revoke access on GitHub* (github.com/settings/apps/authorizations).

## 2. Registration, by the owner, on github.com (free)

Settings → Developer settings → GitHub Apps → New GitHub App:

| Field | Value |
|---|---|
| Name / slug | e.g. `VEKAID` (the slug goes into `VEKAIDGitHubAppSlug`) |
| Homepage URL | the public VEKAID page |
| Callback URL | none needed for Device Flow (GitHub may require one: the homepage is acceptable) |
| **Enable Device Flow** | **checked** |
| Expire user authorization tokens | **checked** (8-hour tokens, refresh token) |
| Request user authorization during installation | unchecked |
| Webhook | **inactive** (no backend) |
| Repository permissions | **Metadata: Read-only** (mandatory), **Issues: Read-only**, **Pull requests: Read-only**. Everything else: No access |
| Organization / account permissions | No access |
| Where can it be installed | Any account |

Then:
- copy the **Client ID** (public, like `Iv23li…`) into the repository variable `VEKAID_GITHUB_APP_CLIENT_ID`,
  and the slug into `VEKAID_GITHUB_APP_SLUG`. The IPA recipe will write them into Info.plist the same way as
  `VEKAID_GITHUB_OAUTH_CLIENT_ID` (`Tests/configure-ipa-github-auth.py`); that wiring is the next step once
  the app exists;
- **do not generate a client secret or a private key.** Neither is used. If GitHub generates one, it never
  goes into Git, the IPA, a journal or a chat.

## 3. Flows

**Sign-in.** `POST github.com/login/device/code` (client_id only) → the user enters the code on
github.com/login/device → `POST github.com/login/oauth/access_token` with the device code → user access token
(8 h) + refresh token (months). Stored in the Keychain, this device only (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`,
not synchronizable), service `com.vekaid.app.github-app.v1`.

**Refresh.** When the 8-hour token has expired: `grant_type=refresh_token` with client_id and refresh token.
GitHub's documentation states that the client secret is not required for tokens obtained by Device Flow
(GHES documentation, cross-checked by search; **re-verify on docs.github.com**, unreachable from this session).
If refresh fails, the tokens are deleted and the user signs in again.

**Reading.** Only `/user/installations`, `/user/installations/{id}/repositories` and
`/repos/{owner}/{repo}/issues` with the user's own token. A user token can only read what **both** the user
and the installation can access, so a user never sees the owner's repositories or anyone else's.

**Defence in depth (in the app).** Each installation must belong to the configured slug and hold only
`read` on `metadata`, `issues`, `pull_requests`; anything else (write, contents, a foreign app) shows nothing.
Repository and item URLs must match `https://github.com/{full_name}/…`. Responses are size-capped, no redirect
is followed, no cache or cookie is kept.

**Revocation.**
- In the app: *Sign out on this device* deletes both tokens.
- On GitHub: *Revoke access* (authorizations page) invalidates every token; uninstalling or narrowing the
  installation removes repositories immediately (the next refresh shows the new selection).
- The API `DELETE /applications/{client_id}/token` needs the client secret: it would need a backend, so it is
  **not** used. The GitHub settings link covers revocation without a secret.

## 4. Backend prerequisites

None for this read-only feature. A backend becomes necessary only for: webhooks (live updates),
installation tokens (acting as the app, needs the private key, server-side only), or server-side revocation.
None of them is planned.

## 5. Tests

- Unit: configuration, no `client_secret` in any request, token and refresh parsing, error mapping, expired
  credential sends nothing, only user-scoped endpoints, foreign app / write / extra permission refused,
  spoofed or traversal repository URLs refused, pull requests split from issues, mission from an issue,
  16-language copy.
- Not yet possible: live sign-in (no registered app). Scenario B (a fictional user signs in, sees only their
  own selected repositories, revokes) runs once the app exists, with a test GitHub account that is not the owner's.
