# LC-014 — Spawn & loot tuning data

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P1 | ✅ Built | — | T-23 |

## Story
As **the designer**, I want **all tuning values in data files**, so that **balance changes need no code**.

## Why it matters
Fast tuning.

## Detailed flow
1. Weapons, loot tables and timers in `.tres` and the config script.
2. Server can load new values for the next match.

## Acceptance criteria
- **AC1:** All tuning in data.
- **AC2:** No magic numbers in rules code.
- **AC3:** Next-match reload.
- **AC4:** Sim reports results after changes.

## Edge cases
| Case | Handling |
|---|---|
| Bad value | Validation |
| Mismatch client/server | Version check |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/modes/last_call/last_call_config.gd`, `game/data/`.

## Telemetry
—

## Test plan
- Sim in CI.

## Out of scope
Remote config (LIVE-004).

## Status
✅ Built — `last_call_config.gd` (T-23)
