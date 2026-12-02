# LC-001 — Harbour District greybox

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | D-38, T-23 |

## Story
As **the developer**, I want **a playable blockout of Harbour District**, so that **we test the layout before art**.

## Why it matters
Layout and flow must be fun before expensive art.

## Detailed flow
1. `HarbourMap` builds 9 sectors (200 m each, 600 × 600 m) from text-authored pieces: warehouses, metro, rooftops, apartments, market, nightclub, containers, fish market, docks.
2. Enterable buildings with ramps and roof access.
3. Navmesh baked at load for bots.

## Acceptance criteria
- **AC1:** All 9 sectors exist: warehouses, metro, rooftops, apartments, market, nightclub, containers, fish market, docks.
- **AC2:** The map is built from code/text, so it can be changed without a desktop editor.
- **AC3:** Bots can navigate the map using a navmesh built at load.
- **AC4:** The whole map draws in about 60 draw calls.
- **AC5:** `map_check.tscn` passes: every spawn and key point is reachable and safe.

## Edge cases
| Case | Handling |
|---|---|
| Spot unreachable by bots | map_check flags it |
| Player stuck in geometry | Collision fixes + unstuck |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `game/modes/last_call/harbour_map.gd`, `game/world/greybox.gd`, `greybox_batch.gd`.

## Telemetry
Deaths by sector.

## Test plan
- `tests/tools/map_check.tscn`; `last_call_sim`.

## Out of scope
Art pass (LC-002).

## Status
✅ Built — #12
