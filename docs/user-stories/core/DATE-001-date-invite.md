# DATE-001 — Date invite

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-123 |

## Story
As **a connected player**, I want **to invite my connection to a Date Night**, so that **we spend time together in-game**.

## Why it matters
Dates turn connections into relationships.

## Detailed flow
1. Invite from the phone; accept/decline/schedule up to 7 days ahead.
2. Trust Level ≥ 2 and Chemistry ≥ 20 % for both.

## Acceptance criteria
- **AC1:** Invite/accept/decline/schedule.
- **AC2:** Gates enforced.
- **AC3:** DND respected.
- **AC4:** Blocked can't invite.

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
—

## Status
✅ Built — #66, #86
