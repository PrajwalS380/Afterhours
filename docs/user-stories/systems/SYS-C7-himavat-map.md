# SYS-C7 — Himavat Range map: the mountains between islands

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| C7 (vision §19.4) | Lead (+ art, priced first) | C | P0 | SYS-W3 streaming, SYS-W4 recipe, SYS-C4 weather, DR-025 climbing | D-73, D-02, D-65 |

## Story
As a **player on the Crossing**, I want **real mountains (passes, glaciers, cliffs, villages, monasteries, rope
bridges)**, so that **the journey to the next island feels huge and dangerous**.

## Why it matters
The Crossing (DR-025…027) happens here. It's the first map outside Kalapur and a big art job.

## Detailed flow
1. Terrain from heightmaps (generated or CC0 DEM-style data), split into streaming cells (SYS-W3).
2. Route network (DR-026): 3–7 day routes seeded per World across fixed terrain; camps at fixed sites.
3. Materials: snow, rock, ice, scree; CC0 textures; snow wetness/deformation on high tier.
4. Points of interest: villages, monastery, abandoned army post, rope bridges, ice caves (fictional).
5. Hero render set for owner review, as with every district (SYS-W4).

## Acceptance criteria
- **AC1:** Priced art plan approved before any paid work (D-02); CC0-only version possible as fallback.
- **AC2:** Streaming and frame budgets met (SYS-W3).
- **AC3:** Climbing surfaces tagged for DR-025 rules; map_check verifies every route is climbable.
- **AC4:** Owner approves the hero renders.

## Edge cases
| Case | Handling |
|---|---|
| Player falls off the map edge | Kill volume + respawn at the last camp |
| Free assets don't cover a needed piece (monastery, rope bridge) | Built from simple text-authored meshes, or listed for paid art with a price (D-02) |

## Safety, privacy & owner rules
Fictional range; no real religious site used as a battleground.

## Tech notes
`game/scenes/himavat/`, heightmap tools in `tools/terrain/`.

## Telemetry
Route choices, deaths by area, time per stage.

## Test plan
map_check routes, streaming walk, hero renders.

## Out of scope
Survival rules (DR-027), Crossing state (DR-026).
