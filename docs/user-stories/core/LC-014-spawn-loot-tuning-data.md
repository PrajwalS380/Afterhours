# LC-014 — Spawn & loot tuning data

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P1 | 🟡 Partly built | — | T-23 |

## Story
As **the designer**, I want **all tuning values in data files**, so that **balance changes need no code**.

## Why it matters
Fast tuning.

## Detailed flow
1. Weapons, loot tables and timers in `.tres` and the config script.
2. Server can load new values for the next match.

## Acceptance criteria
- **AC1:** Weapons, loot tables and timers are all in data files.
- **AC2:** The rules code contains no tuning numbers.
- **AC3:** A game server can load new tuning values for its next match without a new build.
- **AC4:** The CI sim prints extraction and wipe rates after a change.

## Edge cases
| Case | Handling |
|---|---|
| Bad value | Validation |
| Mismatch client/server | Version check |

## Safety, privacy & owner rules
- Tuning can never add paid advantages (ECO-006).

## Tech notes
- `game/modes/last_call/last_call_config.gd`, `game/data/`.

## Telemetry
Sim results per tuning change (extraction rate, wipe rate, TTK).

## Test plan
- Sim in CI.

## Out of scope
Remote config (LIVE-004).

## Status
🟡 Partly built — Built: all tuning in `last_call_config.gd` and `.tres` data, checked by the sim (T-23). Missing: loading new values for the next match without a new build (needs remote config, LIVE-004).
