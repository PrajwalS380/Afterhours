# CON-008 — Remove connection

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | D-103 |

## Story
As **a player**, I want **to remove a connection quietly**, so that **I can move on without drama**.

## Why it matters
Low-drama exits.

## Detailed flow
1. Remove from the list.
2. Quiet and mutual; Reveal level and chat reset; 30-day wait for re-request.

## Acceptance criteria
- **AC1:** No notification.
- **AC2:** Reveal + chat reset.
- **AC3:** 30-day wait.
- **AC4:** Mutual.

## Edge cases
| Case | Handling |
|---|---|
| Shared crew | Crew stays |
| Partner status | Ends via DR-078 |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `connections.ts`, `reveal.ts`.

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #45
