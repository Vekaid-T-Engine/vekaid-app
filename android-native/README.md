# VEKAID Native — Android (Kotlin, Jetpack Compose, Material 3)

This branch is separate from the iOS delivery (`claude/vekaid-v24-autonomous-engineering-qn3ffn`, PR #177), so Android never slows iOS down. SwiftUI does not compile for Android: this is a native Kotlin/Compose app. It shares contracts with iOS but does not copy its UI.

## What is shared with iOS (single sources, checked in CI)

| Shared | Source | Check |
|---|---|---|
| Colour tokens and the dark-mode elevation | `shared/design/vekaid-tokens.json`, identical to `VEKAIDDesign.swift` | `tools/check_token_parity.py`, `core` tests |
| 88 reviewed strings × 16 languages: dock, onboarding, account, subscription, privacy, support | `shared/i18n/vekaid-shell.json`, extracted from the iOS Swift tables (no machine translation) | `tools/extract_shared_copy.py` + `git diff --exit-code` |
| Android resources `values*/strings.xml` | Generated from the shared copy plus `tools/android_only_copy.json` (3 Android-only strings) | `tools/generate_android_strings.py --check` |
| Plans and the yearly-saving rule | `core/SubscriptionCatalog.kt`, same identifiers as StoreKit | `core` tests |

## What exists in this first milestone

- **Welcome:** official silver V, promise, three values, choose a goal / explore as a guest / "I already have an account". The goals route to the same destinations as on iOS.
- **Sign-in:** Google sign-in is shown as not enabled, with its reason (no client ID yet), so no sign-in is simulated. Guest mode keeps every feature.
- **Navigation:** Material 3 navigation bar with the five historical destinations. System back returns to Home first. Edge-to-edge, predictive back declared.
- **Profile:** account (guest), Premium status with the Google Play "offers unavailable" message, sync not enabled, privacy, support pending.
- **Home, Work, Academy, Intel:** an explicit "Android version in progress" panel. Their features exist on iOS and are ported next; nothing is presented as working when it is not.
- **Platform settings:** the 16 languages in the per-app language settings (Android 13+), RTL supported, no permission requested, no cloud backup of personal data (`data_extraction_rules.xml`).

## Not yet done, and why

| Item | Status | Prerequisite |
|---|---|---|
| Feature ports (Academy, missions, Workspace, Studio, Live, Veille) | To do, screen by screen | Shared data contracts, starting with Academy JSON and missions |
| VEKAID's custom dock glyphs | Material icons for now | Convert the iOS glyphs to vector drawables |
| Google sign-in (Credential Manager) | Not enabled | OAuth client ID for `com.vekaid.app` (free); ID-token check on a backend once one exists |
| Play Billing | Not integrated | Play Console account (one-time fee: owner decision), products, a merchant profile |
| Signed AAB / Play App Signing | Unsigned AAB only | Play Console; the upload key never goes into GitHub |
| Data safety form, content rating, app access, target audience, closed test (12 testers / 14 days for personal accounts) | Not started | Play Console |
| Public account-deletion web link | Not started | A public page (Play requirement when accounts exist) |
| Screenshots and TalkBack pass | UNVERIFIED | Emulator or device run in CI |

## Build

- **Without the Android SDK:** `./gradlew -p core test` builds and tests the pure-Kotlin rules. This works in Claude's container.
- **With the Android SDK** (CI: `.github/workflows/native-android-build.yml`, Linux runner): `./gradlew :app:lintDebug :app:assembleDebug :app:bundleRelease` produces a debug APK for testing and an unsigned release AAB.
