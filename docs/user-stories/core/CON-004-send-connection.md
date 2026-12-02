# CON-004 — Send connection

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | D-103, D-104 |

## Story
As **a player**, I want **to send a friend or date connection to someone I just played with**, so that **we can stay in touch**.

## Why it matters
The main social action.

## Detailed flow
1. From People from this match or Recently played.
2. Respects discovery mode and two-way dating preferences.
3. One waiting request per person.

## Acceptance criteria
- **AC1:** Respects receiver's settings.
- **AC2:** One request per person per match.
- **AC3:** Blocks respected.
- **AC4:** No reward for sending (CON-009).

## Edge cases
| Case | Handling |
|---|---|
| Receiver Just Play | Friend only |
| Already connected | Hidden |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `connections.ts`, `connections_screen.gd`.

## Telemetry
Requests, accept rate.

## Test plan
- `test_people_screens.gd`.

## Out of scope
Crew invites (DR-014); date invites (DATE-001).

## Status
✅ Built — #45, #51
