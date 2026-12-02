# MM-003 — Bot backfill

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead | 1 | P0 | ✅ Built | — | T-21 |

## Story
As **a player**, I want **matches to start quickly even with few players online**, so that **I don't wait**.

## Why it matters
Early game has few players; waits kill retention.

## Detailed flow
1. Match starts within 60 s; empty seats filled with bot duos.
2. Bots marked `is_bot`.
3. Bots never appear in social flows.

## Acceptance criteria
- **AC1:** Start within 60 s.
- **AC2:** Bots fill empty seats.
- **AC3:** Bots excluded from Afterparty, connections, vouches.
- **AC4:** Bots play by the same InputCommand rules.

## Edge cases
| Case | Handling |
|---|---|
| All humans leave | Match ends cleanly |
| Bot takes over a disconnected seat | After the reconnect window |

## Safety, privacy & owner rules
- Players can see who is a bot after the match.

## Tech notes
- `game/net/server_match.gd`, `game/ai/bot_brain.gd`.

## Telemetry
Bot share per match.

## Test plan
- Online smoke; `bot_sim.tscn`.

## Out of scope
—

## Status
✅ Built — #12, #73
