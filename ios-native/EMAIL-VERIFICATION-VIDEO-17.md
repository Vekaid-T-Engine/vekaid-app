# Video 17 — lower-friction email confirmation

26 December 2026. @GUHMP4, c7fd38de435545e0b0197ff610de0d62.mp4 (61 s). Visual and caption sampling; speech not independently transcribed. Creator shows a confirmation link that interrupts onboarding, then a short code entry. Firebase REST currently sends an action link, not a configurable six-digit email OTP. Do not invent a code, add a paid provider, expose keys, or change identity backend. Official reference: https://firebase.google.com/docs/reference/rest/auth/#section-send-email-verification.

Implemented: dedicated pending verification stage (no competing credential form); address displayed in-memory only; clear password after pending state; auto-check once on return from background, manual check retained; 60-second countdown after successful send or resend; cancellation returns to form; account opens only after Firebase lookup confirms same UID and emailVerified true. Failed requests remain visible. No persistent pending token or password, no new SDK, no external analytics. Existing guest path, account data isolation and native controls retained.

Test: existing recorded transport verifies server authority; extended resend test checks throttling and clearing state. Physical-device email flow requires the separately approved Firebase configuration, absent from ordinary unsigned candidate IPA. No claim of live verification or conversion improvement. 


## Reprise du 27 décembre
La priorité est de réduire l’interruption réelle de l’utilisateur, sans transformer le lien Firebase en une fausse saisie de code. Lors de la recette, ouvrir la boîte mail depuis le téléphone, suivre le lien authentique, retourner à VEKAID, vérifier la validation automatique et le bouton manuel. Démontrer aussi l'échec réseau, le lien expiré, l'annulation et le délai avant renvoi. Aucun mot de passe, lien de confirmation ni jeton ne doit apparaître dans les journaux ou la preuve de recette. En absence de configuration fournisseur vérifiée, classer le point comme intégré au code et non validé en conditions réelles. Préserver la connexion Apple, Google et le mode invité tels qu'ils sont actuellement configurés.
