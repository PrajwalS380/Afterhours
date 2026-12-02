# CON-007 — Recently played

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 2 | P1 | ✅ Built | — | D-106 |

## Story
As **a player**, I want **a list of recent real players**, so that **I can connect later**.

## Why it matters
Second chance to connect.

## Detailed flow
1. Game server sends the roster; `recently_played` lists humans only.
2. Last 20 matches / 50 people / 7 days; blocked hidden.

## Acceptance criteria
- **AC1:** Humans only.
- **AC2:** Limits as listed.
- **AC3:** Connection rules apply.
- **AC4:** Blocked hidden.

## Edge cases
| Case | Handling |
|---|---|
| Same person many matches | One entry |
| Deleted player | Removed |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/recent.ts`, `match_report.gd`.

## Telemetry
Connects from recent.

## Test plan
- `test_match_report.gd`.

## Out of scope
—

## Status
✅ Built — #37, #45
