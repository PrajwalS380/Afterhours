# HUB-002 — Mode select

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead | 2 | P0 | 🟡 Partly built | — | — |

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
- Modes that need the 18+ gate (all online modes) stay locked until it is done.

## Tech notes
- `boot.gd` mode picker; matchmaking stats RPC.

## Telemetry
Mode picks.

## Test plan
- `test_lobby.gd`.

## Out of scope
Private rooms (MM-007); ranked (MM-011).

## Status
🟡 Partly built — Built: mode picker, remembered choice (#53). Missing: player counts and wait times (need server data).
