# MM-007 — Private rooms

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 4 | P1 | ⬜ Not started | — | — |

## Story
As **a player**, I want **private rooms with a code**, so that **I can play with my group**.

## Why it matters
Groups, practice and creators.

## Detailed flow
1. Create a room; share a code.
2. Custom rules (bots on/off).
3. No MMR change, limited XP.

## Acceptance criteria
- **AC1:** Code join works.
- **AC2:** Custom rules.
- **AC3:** No MMR changes, limited XP.
- **AC4:** Blocked players can't join each other's room.

## Edge cases
| Case | Handling |
|---|---|
| Code leaked | Owner can kick and change the code |
| Room empty | Closes after 5 min |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- Room RPCs + allocator.

## Telemetry
Rooms per day.

## Test plan
- Room tests.

## Out of scope
League rulesets (DR-085).

## Status
⬜ Not started — Stage 4
