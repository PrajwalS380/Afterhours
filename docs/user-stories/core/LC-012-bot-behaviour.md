# LC-012 — Bot behaviour

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | 🟡 Partly built | — | T-21 |

## Story
As **a player**, I want **bots that play believably**, so that **matches feel alive**.

## Why it matters
Bots fill early matches.

## Detailed flow
1. Loot, fight, retreat, search, revive, follow partner, vault obstacles, extract.
2. Difficulty dial 0–1 by MMR.
3. Never perfect aim.

## Acceptance criteria
- **AC1:** Bots loot, fight, retreat, search, revive, follow their partner, vault obstacles and extract.
- **AC2:** Bot difficulty comes from the match's MMR.
- **AC3:** Bot aim always has some wobble (never perfect).
- **AC4:** Bots only act through InputCommands, like players.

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
🟡 Partly built — Built: loot, fight, retreat, search, revive, follow, vault obstacles, extract; aim wobble never 0 (#10, #23). Missing: difficulty from MMR (today a random 0.3–0.5 dial, partner bots 0.55).
