# Video 05 — Measure product value instead of guessing

Source: @GUHMP4, video 56682a5b496c45ab94d64a344d7b17f6.mp4, 81 s. Around 11 s: contrast between guessing and data. Around 33–38 s: examples of event counts and named events (onboarding completion, receipt scan, meal plan, paywall). The +20% conversion and 5× decision speed graphics are not supported by a visible primary source or method; do not treat them as forecast, fact or KPI. Screens are CleanPlate examples, not VEKAID data. Audio not assessed.

## Decision
PostHog Product Analytics advertises one million events/month free, no card needed for the free tier. Beyond free usage, paid usage is possible on a paid configuration. No PostHog workspace/key, SDK, external analytics, session recording, auto-capture, advertising ID or user identification is enabled here. Preserve the existing local mission/Academy progress and MetricKit crash diagnostics. For a professional security-related app, minimize data before evaluating a third-party provider. Use opt-in device-level action counters, disabled by default, deletable, and explicit manual share only; no new dependencies or paid service. No retrospective data collection from earlier activity. No individual answers, mission content, account, date, session identifier, IP address or event payload. Counters do not distinguish accounts on one device; make this visible. If later cloud metrics are considered, require a real purpose, current privacy review, region/retention, opt-in and withdrawal, tested budget controls, and user authorization; no replay/autocapture.

## Event dictionary (v1)
| Event | Count only when | Never imply |
|---|---|---|
| mission_created | A new single-mission creation path successfully persists via RootView.save; batch import and edits excluded | Unique user or work completed |
| academy_session_first_answer_saved | First answer successfully saved and recorded in a session | Opening a view, user identity |
| academy_session_all_answers_saved | All distinct answers successfully saved, correct or not | Mastery or certification |
| academy_session_summary_reached | Advance transitions an answered session to finished; one transition per session | User read the entire summary |
| briefing_manual_refresh_requested | User taps manual reload; automatic fetch excluded | A new edition was published or refresh succeeded |

Counters are capped at 1,000,000 each. Clear or disable deletes the stored counters; no change to progression or mission data. Reports only contain known event names and counts. No onboarding metric yet: opt-in is accessible after onboarding; don't collect before the user's consent. No paywall metric while no offer is active. Counts are action totals, not conversion, distinct users, retention or matched funnels; sessions can cross opt-in/reset. Do not divide them to fabricate conversion. Review alongside reproducible usability testing and feedback (video 04). If a tester chooses to share aggregates, treat them as voluntary small-sample evidence, not representative of a whole user population.

## Test and release gate
Unit tests for opt-in, deletion, capped allowlist, strings; UI recipe for privacy settings and enabling/disabling; verify actual actions on iPhone during cumulative release. Static inspection first; no compilation or IPA in this batch. The product metrics screen is reachable via Profile > Account > Privacy. Existing commercial and visual gates remain unchanged. No Figma requirement.

Reference: https://posthog.com/product-analytics/pricing ; https://posthog.com/docs/session-replay/mobile .
