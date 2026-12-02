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
- **AC1:** The removed person gets no notification.
- **AC2:** Removal resets the reveal level, shared numbers and chat for both.
- **AC3:** The removed player can't send a new request for 30 days.
- **AC4:** Both sides lose the connection at the same time.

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
Removals per week; time from connection to removal (aggregated).

## Test plan
- Server tests.

## Out of scope
Partner endings (DR-078).

## Status
✅ Built — #45
