# LC-004 — Loot & Cash spawns

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **loot and Cash across the map**, so that **exploring is rewarding**.

## Why it matters
Risk/reward drives movement.

## Detailed flow
1. Risk-tier loot tables per sector.
2. Cash in registers, safes and cash couriers.

## Acceptance criteria
- **AC1:** Data-driven tables by risk.
- **AC2:** Cash sources: registers, safes, couriers.
- **AC3:** Deterministic per seed.
- **AC4:** Bots loot by the same rules.

## Edge cases
| Case | Handling |
|---|---|
| Loot under geometry | map_check |
| Courier stuck | Navmesh re-route |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `game/data/item_table.gd`, `game/actors/courier.gd`, `game/modes/last_call/last_call_config.gd`.

## Telemetry
Loot pickup heatmap.

## Test plan
- `test_items.gd`; sim.

## Out of scope
Clue items (SYS-M3).

## Status
✅ Built — #12
