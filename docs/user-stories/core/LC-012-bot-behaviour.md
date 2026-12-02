# LC-012 — Bot behaviour

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | T-21 |

## Story
As **a player**, I want **bots that play believably**, so that **matches feel alive**.

## Why it matters
Bots fill early matches.

## Detailed flow
1. Loot, fight, retreat, search, revive, follow partner, vault obstacles, extract.
2. Difficulty dial 0–1 by MMR.
3. Never perfect aim.

## Acceptance criteria
- **AC1:** All behaviours.
- **AC2:** Difficulty by MMR.
- **AC3:** Aim wobble never 0.
- **AC4:** Same InputCommand rules.

## Edge cases
| Case | Handling |
|---|---|
| Bot stuck | Navmesh re-route |
| Bot in a blackout | Flees |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `game/ai/bot_brain.gd`.

## Telemetry
Bot accuracy.

## Test plan
- `bot_sim.tscn`.

## Out of scope
Syndicate squads (DR-039).

## Status
✅ Built — #10, #23
