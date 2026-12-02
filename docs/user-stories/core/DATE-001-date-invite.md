# DATE-001 — Date invite

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-123 |

## Story
As **a connected player**, I want **to invite my connection to a Date Night**, so that **we spend time together in-game**.

## Why it matters
Dates turn connections into relationships.

## Detailed flow
1. Invite from the Dates screen (inside the phone once PHN-001 exists); accept/decline/schedule up to 7 days ahead.
2. Trust Level ≥ 2 and Chemistry ≥ 20 % for both.

## Acceptance criteria
- **AC1:** A player can invite a connection to a date now or up to 7 days ahead; the other can accept or decline.
- **AC2:** Both need Trust Level 2 and 20 % Chemistry.
- **AC3:** Invites are refused during the receiver's do-not-disturb or quiet hours.
- **AC4:** Players who blocked each other can't invite each other.

## Edge cases
| Case | Handling |
|---|---|
| Declined | Silent |
| Scheduled time passes | Expires |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `server/src/social/dates.ts`, `dates_screen.gd`.

## Telemetry
Invites, accepts.

## Test plan
- `test_dates.gd`.

## Out of scope
The date places themselves (DATE-002, DATE-006).

## Status
✅ Built — #66, #86
