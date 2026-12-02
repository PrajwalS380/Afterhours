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
- **AC1:** Scheduled check-in.
- **AC2:** Help screen.
- **AC3:** No location tracking.
- **AC4:** Works offline.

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
—

## Test plan
- —

## Out of scope
—

## Status
⬜ Not started — Stage 6
