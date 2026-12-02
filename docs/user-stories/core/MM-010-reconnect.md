# MM-010 — Reconnect

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **to rejoin my match after a network drop**, so that **I don't lose my run**.

## Why it matters
Mobile networks drop often.

## Detailed flow
1. On drop, the character stays in the world (crouched) up to 90 s.
2. The same player rejoins the seat with state restored.
3. After 90 s a bot takes over.

## Acceptance criteria
- **AC1:** 90 s window.
- **AC2:** State restored on rejoin.
- **AC3:** Bot takeover after.
- **AC4:** Works over DTLS.

## Edge cases
| Case | Handling |
|---|---|
| Drop during extraction | Seat kept |
| Switch Wi-Fi → mobile | Rejoin with new address |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/net/server_match.gd`, `client_match.gd`.

## Telemetry
Reconnects.

## Test plan
- `test_netcode.gd`; online smoke.

## Out of scope
—

## Status
✅ Built — #15
