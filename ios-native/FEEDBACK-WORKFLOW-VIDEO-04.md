# Video 04 — listen, prioritize, close the feedback loop

Source: @GUHMP4, video 378175bfce1347f4ab2e521e8ce1fb88.mp4 (88.67 s). Around 42–55 s: a settings entry opens a feedback board, existing requests have reactions, a roadmap displays backlog/next up, a new request has title and description, and the developer receives an email. Visual observation, not an audio transcript. The principle is to listen instead of guessing.

## Decision — zero additional cost
Featurebase offers a one-seat Free plan including feedback; its pricing lists API/MCP/webhooks under Growth. A real Featurebase workspace/portal URL and account are not configured here. Do not start a paid trial or install a tracking SDK. The existing public GitHub repository is the operational interim board: users with GitHub accounts can open issues, react or comment; maintainers can triage and assign statuses. No separate database, token or server, no copy of CleanPlate's interface, no automatic posting. Native private draft sharing and existing support remain available. No email delivery is assumed; maintainer watches/notification preferences determine delivery. Public board is not a private support inbox. Never put secrets, private logs, health or personal details in public issues.

## An actual feedback loop, with evidence
1. Capture the user's goal and category in the existing form; title optional and version explicitly opt-in. No account data attached.
2. Before posting, consult existing issues, add a relevant reaction or comment instead of duplicating a request. From the app, open the real public issue board or new issue page; publication happens on GitHub with user consent and GitHub sign-in where required. No draft text is put into a URL.
3. For an actionable new request, use the proposed bilingual issue form. It lives on the cumulative branch until normal release; GitHub only exposes issue templates on the default branch. The generic new issue link works independently of the template.
4. Maintainer review: use the existing backlog, check duplicates and reproducibility, classify affected workflow and severity; prioritize by user need, impact, safety and effort, not votes alone. A reaction is a signal, not a statistically representative measure.
5. Track accepted items through the existing issue/PR process. Use a linked issue and commit/PR, mark implemented only with evidence, mark released only after the actual build/artifact has been tested. Closed issues alone do not prove delivery. Rejected/deferred items receive a reason; no promised deadline without evidence.
6. Roadmap: the same issues/PRs are the source; a curated public roadmap can be added later if useful, but do not publish internal details or invent statuses. Avoid a duplicate task system and duplicate agents. Notifications are controlled by GitHub subscription preferences, not an app-owned mail system.

## Verification
Static public URLs with no message/identity parameters; external links visibly marked and user-initiated. Test local title boundaries, no-title compatibility, exact endpoints, no private text URL, visibility of both links, then manual browse/post under a test account when authorized. Never create a fake product request just to test. No build or IPA now. The prior 7-stage process remains; incorporate collection/triage in stages 1–3 and close the loop at stages 6–7.

References: https://www.featurebase.app/pricing ; https://feedback.featurebase.app/help/articles/7608294-featurebase-pricing-explained ; https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/creating-an-issue ; https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/configuring-issue-templates-for-your-repository .
