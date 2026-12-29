# Auth email presentation — build 70 (deployment pending)

Current device evidence: the owner received the reset email and confirmed the link could work; Gmail placed it in spam and attributed this to prior reputation of the Firebase bounce domain. A native UI change alone cannot change the actual sender, DKIM/SPF, inbox placement, Firebase-controlled templates, or verified sender logo.

## Native changes
The app now sends the explicitly selected application language to Firebase for outgoing account-action email, uses a distinct dark welcome background, and offers an explicit account/guest entry. Existing secure same-project verification handling is preserved.

## Firebase console configuration (not applied here)
Use the existing project, Authentication > Templates. Keep the current action handler and its authorized domain until a new domain is actually verified. Change the sender display name to VEKAID where supported. Use the project-owned display name and subject; never impersonate another provider. Keep %LINK% exactly as provided by Firebase wherever template editing is supported.

Suggested password-reset copy, FR:
- Subject: Réinitialise ton mot de passe VEKAID
- Bonjour,
- Tu as demandé à modifier le mot de passe de ton compte VEKAID. Pour choisir un nouveau mot de passe, utilise le lien sécurisé ci-dessous.
- Réinitialiser mon mot de passe: %LINK%
- Si tu n'as pas fait cette demande, tu peux ignorer cet e-mail. Ton mot de passe ne sera pas modifié.
- L'équipe VEKAID

Suggested verification subject: Confirme ton adresse e-mail VEKAID. The default verification body may not be editable via Firebase's standard console; do not claim that a custom HTML template is active. A fully branded, clickable HTML button and logo require an authorized sending configuration and a trusted backend generating links (never a client-side Admin SDK or mail key). Do not enable a billed plan, buy a domain, or change DNS without owner authorization. A verified inbox logo is a separate mail-provider feature, not a guaranteed result.

Official documentation: https://firebase.google.com/docs/reference/rest/auth ; https://firebase.google.com/docs/auth/custom-email-handler ; https://firebase.google.com/docs/auth/admin/email-action-links

## Acceptance on physical iPhone
Fresh test account receives verification; email language matches app; link opens directly; verification really changes server account state; app rechecks on foreground; resend is rate-limited; reset changes password; old password stops working; subsequent login succeeds. Inspect inbox placement on fresh test mailbox and sender identity. Never paste or commit real email action codes. Do not mark any acceptance complete until observed.
