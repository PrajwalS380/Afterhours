# LC-011 — Chemistry event logging

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | B-4 |

## Story
As **the platform**, I want **duo teamwork events recorded**, so that **Chemistry can be calculated**.

## Why it matters
Chemistry (TRU-003) needs evidence.

## Detailed flow
1. Game server logs revives, rescues, shared vaults, trade kills, pings followed, proximity time, joint extraction.
2. The match report sends them to Nakama for ticket-verified players.

## Acceptance criteria
- **AC1:** The match report counts revives, rescues, shared vaults, trade kills, pings followed, time near each other and joint extraction for each duo.
- **AC2:** Only real, ticket-verified players get these counts.
- **AC3:** The counts reach Nakama in the end-of-match report.
- **AC4:** The report never includes chat text.

## Edge cases
| Case | Handling |
|---|---|
| Bot partner | Not counted |
| Report lost | Retry |

## Safety, privacy & owner rules
- Privacy: counts only.

## Tech notes
- `game/net/match_report.gd`, `server/src/social/trust.ts`.

## Telemetry
Events per match by type (to tune Chemistry).

## Test plan
- `test_match_report.gd`.

## Out of scope
The Chemistry formula itself (TRU-003).

## Status
✅ Built — match report + Chemistry #38, #42
