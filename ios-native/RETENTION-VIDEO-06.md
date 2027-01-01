# Video 06 — respectful re-engagement

The existing daily Academy reminder remains available, including reminders scheduled by older builds. New alternative: select an inactivity reminder (one non-repeating local notification 72 hours after foreground activation, or after explicit save). One identifier shared by both modes; explicit authorization only on save; lifecycle never prompts; cancellation clears mode and pending/delivered reminder. No remote push provider, analytics, device identifiers, badges, subscription or account-specific data. The generic Academy copy is intentionally privacy-preserving; no progress count on lock screen. No new packages, no paid service.

## Acceptance recipe (physical device / Xcode, not yet executed)
1. Fresh install: open profile reminders; no notification permission before explicit save, no scheduled request.
2. Select daily, save with valid time, allow; exactly one pending repeating calendar request, planned date displayed.
3. Switch to inactivity and save: same identifier and non-repeating 259200-second trigger; next date visible, daily request replaced.
4. Foreground activation before due date re-arms the one-shot; if user does not reopen, only one delivery; no repeated campaign. Use an isolated test configuration / inspect pending requests, not a shortened production interval.
5. Turn off while pending and after delivery; no next notification, no foreground rearm. Settings permission denied: no rearm or new prompt. Denial state visible.
6. Existing daily reminder without preference key survives update. Mode switch/cancel while foreground activation in flight is serialized.
7. Test both languages and larger text; do not change native navigation, Apple Glass or Academy data. Verify scheduling with Focus/notification settings, which determine delivery. No claim of exact presentation time or guaranteed retention.

The video displays 39%, 2–3x and 10% claims without identifiable primary methodology; not verified and not VEKAID data. Source: Apple's HIG notifications (https://developer.apple.com/design/human-interface-guidelines/notifications/) and same-identifier replacement (https://developer.apple.com/documentation/usernotifications/unnotificationrequest/identifier).
