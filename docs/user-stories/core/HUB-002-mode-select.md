# HUB-002 — Mode select

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead | 2 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **to choose a mode and queue type**, so that **I play what I like**.

## Why it matters
Clear choice and expectations (wait times).

## Detailed flow
1. Mode picker: LAST CALL online / vs bots, Bot Practice, Training Range (later Clue Hunt, Case Files).
2. Shows player counts and estimated wait from the server.
3. Remembered.

## Acceptance criteria
- **AC1:** All modes listed.
- **AC2:** Counts and wait time shown.
- **AC3:** Last choice remembered.
- **AC4:** New modes appear via remote config.

## Edge cases
| Case | Handling |
|---|---|
| Mode disabled | Greyed with reason |
| No server | Offline modes only |

## Safety, privacy & owner rules
- —

## Tech notes
- `boot.gd` mode picker; matchmaking stats RPC.

## Telemetry
Mode picks.

## Test plan
- `test_lobby.gd`.

## Out of scope
—

## Status
✅ Built — #53. Counts and wait times need server data.
