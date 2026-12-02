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
- **AC1:** All listed events counted.
- **AC2:** Only for real players.
- **AC3:** Sent in the match report.
- **AC4:** No chat content.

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
—

## Test plan
- `test_match_report.gd`.

## Out of scope
—

## Status
✅ Built — match report + Chemistry #38, #42
