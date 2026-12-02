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
- **AC1:** Only real players appear; bots never do.
- **AC2:** The list keeps the last 20 matches, up to 50 people, for 7 days.
- **AC3:** Sending a request from this list follows the normal connection rules.
- **AC4:** Blocked players never appear.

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
Matches older than 7 days; bots.

## Status
✅ Built — #37, #45
