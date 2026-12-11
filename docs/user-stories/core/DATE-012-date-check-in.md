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
