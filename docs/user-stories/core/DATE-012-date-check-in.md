# DATE-012 — Date check-in

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 6 | P2 | ⬜ Not started | — | — |

## Story
As **a player meeting someone**, I want **check-ins**, so that **I can get help fast**.

## Why it matters
Real-world safety.

## Detailed flow
1. Scheduled "are you okay?" prompt.
2. Quick help screen with helplines and trusted contact.

## Acceptance criteria
- **AC1:** A player can schedule an "are you okay?" check-in.
- **AC2:** The help screen shows helplines and a trusted contact.
- **AC3:** No location is tracked.
- **AC4:** The help screen works offline.

## Edge cases
| Case | Handling |
|---|---|
| No answer | Second prompt |
| Emergency | Emergency number first |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Local notification scheduler.

## Telemetry
Check-ins scheduled and answered (counts only).

## Test plan
- Local notification test; help screen works offline.

## Out of scope
Contacting authorities on the player's behalf.

## Status
⬜ Not started — Stage 6

## Gap plan (2026-12-11, D-1173)
**Build now.** 'Check on me in 30/60/90 min' before a date; a quiet 'Are you okay?' card at that time with 'I'm fine' / 'Get help'. Help screen with helplines works offline. No location is tracked. A trusted contact is stored only on the phone. Whole list: `docs/plans/2026-12-gap-plan.md`.

## Built (2026-12-11, D-1175, D-1208, L-171)
- In the app: "Check on me in 30/60/90 min" (Dates), the "Are you okay?" card with "I'm fine" / "Get help", a firmer second card after 10 minutes, offline help with 112 first, a trusted contact kept only on the phone (`game/social/check_in.gd`, `game/autoload/check_in_watch.gd`, `game/ui/social/check_in_panel.gd`).
- With the app closed: the AfterhoursPhone Android plugin sets two local reminders (at the time, and 10 minutes later). Answering or cancelling removes both. Text is discreet ("Quick check: are you okay?"). Android 13+ asks for notification permission the first time; if refused, the panel says how to allow it (`game/social/phone_reminders.gd`, `tools/android/plugins/afterhours_phone/`).
- Edge cases: debug APKs have no plugin and keep the in-app card; alarms may arrive a few minutes late in deep sleep and are lost on a phone restart (the card still shows on the next open).
- Tests: `tests/unit/test_check_in.gd`, `tests/unit/test_phone_reminders.gd`. The plugin is compiled by `tools/android/build_plugin.sh` in the release workflow; first real-phone check comes with the first release build.
