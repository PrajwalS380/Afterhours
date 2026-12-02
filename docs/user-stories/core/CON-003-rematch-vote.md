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
- **AC1:** Majority rule.
- **AC2:** Real players only.
- **AC3:** Blocked never requeued together.
- **AC4:** Timeout.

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
—

## Status
🟡 Partly built — rematch in the Afterparty #93. Rematch exists in the Afterparty; full requeue not yet.
