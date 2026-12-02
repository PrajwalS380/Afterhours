# DATE-003 — End date instantly

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-123 |

## Story
As **a player**, I want **to leave a date any time**, so that **I always feel safe**.

## Why it matters
Safety is non-negotiable.

## Detailed flow
1. Leave / block / report always visible.
2. The other sees only "date ended".

## Acceptance criteria
- **AC1:** Always visible.
- **AC2:** Instant.
- **AC3:** Neutral message.
- **AC4:** Report shortcut.

## Edge cases
| Case | Handling |
|---|---|
| Leave by mistake | Re-invite possible |
| Blocked | Date ends |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `dates.ts` (`date_end`), `dates_screen.gd`.

## Telemetry
Ends with report.

## Test plan
- `test_dates.gd`.

## Out of scope
—

## Status
✅ Built — #66, #86
