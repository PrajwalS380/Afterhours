# CON-003 — Rematch vote

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 4 | P2 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **to vote for a rematch**, so that **great matches continue**.

## Why it matters
Keeps good groups together.

## Detailed flow
1. Rematch vote in the Afterparty.
2. Majority of real players → same lobby requeued.

## Acceptance criteria
- **AC1:** A rematch starts only if more than half of the real players vote yes.
- **AC2:** Bots don't vote.
- **AC3:** Players who blocked each other are never put back in the same lobby.
- **AC4:** The vote ends after a time limit with no rematch if the majority isn't reached.

## Edge cases
| Case | Handling |
|---|---|
| Tie | No rematch |
| Server busy | Queue |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `afterparty.ts`, matchmaking.

## Telemetry
Rematch rate.

## Test plan
- Server tests.

## Out of scope
Rematch for bots-only matches; private rooms (MM-007).

## Status
🟡 Partly built — Built: rematch option in the Afterparty (#93). Missing: requeueing the same lobby.
