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
- **AC1:** Friends join a room with a code.
- **AC2:** The room owner can switch bots on or off.
- **AC3:** Room matches don't change MMR and give limited XP.
- **AC4:** Players who blocked each other can't be in the same room.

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
