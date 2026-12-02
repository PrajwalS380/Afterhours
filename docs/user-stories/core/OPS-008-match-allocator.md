# OPS-008 — Match allocator

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 1 | P0 | ✅ Built | OPS-004, OPS-005 | T-28 |

## Story
As **the backend**, I want **one game server process per match, assigned by Nakama**, so that **every match is isolated and cleaned up**.

## Why it matters
Isolation means one crash affects one match; per-match tokens stop strangers joining.

## Detailed flow
1. Game servers check in to Nakama with their address and state.
2. `find_match` picks a free server and gives it a fresh per-match token.
3. Players get host/port/token; the server accepts only that token.
4. Servers end the match and free themselves; a 25-minute watchdog kills stuck matches.

## Acceptance criteria
- **AC1:** Allocation returns host/port/token or a clear "no server" error that puts players back in the queue.
- **AC2:** One match per process; process cleaned up after the match or 25 min.
- **AC3:** A server check-in can never erase a fresh match token (race fixed, #109).
- **AC4:** Two servers in the dev stack.

## Edge cases
| Case | Handling |
|---|---|
| All servers busy | Players stay queued with a message |
| Server dies mid-match | Watchdog frees it; players see a clear end |

## Safety, privacy & owner rules
- Tokens per match; DTLS.

## Tech notes
- `server/src/matchmaking.ts`, `game/server/server_heartbeat.gd`.

## Telemetry
Allocation failures, match durations.

## Test plan
- `tests/unit/test_matchmaking.gd`; online smoke in CI.

## Out of scope
Scaling to many VMs (Stage 4).

## Status
✅ Built — #18
