# ProofGate — candidate marketing images
18 December 2026. Scope: seven FR Store compositions and offline generator; not runtime or submission.
- PASS source review: KNOWLEDGE-INDEX blob 09d1e997ce72637743c4c3a0300a936c54124cab; MISSION-GATE 1b0bc74862e18aee01a203322bc0d0b88596b319; APP-STORE-LAUNCH 9584410ca1b5f7c38b550f70f8e98abecca9294e; native DESIGN-TITANIUM-BLUE a005f777da6708eaf50fcd757963a27a237a6f04; STORE-READINESS 443ed33b651bf2057d0f7ecd8c46df66e2436753.
- PASS source provenance: 7/7 PNG match artifact index and zip, capture commit 990540792864eeddc1c9c6fe68d62f530c00ced6.
- PASS integration: 7/7 input-to-output images decoded as PNG/RGB 1206 x 2622, each source and output hash matches manifest.
- PASS negative: independent reviewer corrupts one source byte; exit 1, exact hash mismatch, no output folder created.
- PASS continuous background: reviewer measured adjacent seam mean RGB difference 0.295–0.323 / 255, maximum 4, six seams.
- PASS independent visual/code review: separate read-only reviewer inspected all seven; initial Academy overlay obscured part of revision CTA; author shifted upward and changed first headline. Reviewer rechecked final images, CTA preserved and title not clipped. Final generator SHA256 49c5620f9afbc215a2ca67acecfdbfb23126efcc58971b18a1caec872ca7a8da; final manifest SHA256 5e531740fc923cd7811cfe5b3934a7f54cb93a942a3c256497de12649a81159f.
- PASS proportional security: existing simulator test fixture screenshots only, inspected seven, no account credentials, tokens, private data visibly present; offline compositor reads explicit local inputs, checks hashes before writing. No external scan.
- UNVERIFIED final Store release, final physical iPhone, latest screenshots after merge, iPad and other locale submissions; native CI run 50181348155 overall failure. No paid services, upload, App Store Connect account or native branch modifications.
