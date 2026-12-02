# DR-043 — Tides, diving and fights in water: the Drowned Shelf

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 15 — The Drowned Shelf and Shinrai | Lead | D | P0 | Water and tides D2, survival DR-027, crash-safe events C1, DR-042 (clue types), streaming W3 | D-79, D-65, D-94 |

## Story
As a **player crossing the Drowned Shelf**, I want **tides that rise twice a night, wrecks to dive into for clues and
loot, and fights in shallow water**, so that **the third Crossing is a race against the sea with a new kind of
exploration and combat**.

## Why it matters
Tides make time the enemy: routes open and close, and getting caught below the line is deadly. Diving opens a new
layer of the map (wrecks from every century) where the mystery's oldest clues hide.

## Detailed flow
1. **The third Drift:** the sea drains between Port Verona and Shinrai; the ocean floor rises: wrecks, coral cliffs,
   tidal caves, a sunken city.
2. **Tides:** two high tides per night at **seeded times**; the water rises realistically; caves flood; low routes
   close; boats float up and become usable. Warnings: sound (the sea's roar), the sky, and a HUD tide clock.
3. **Shallow-water combat:** slower movement, muffled sound underwater, weapons that work above water only; diving
   breaks line of sight.
4. **Diving:** a **breath meter**; diving gear (mask, tank, fins) extends time and speed; underwater wrecks hold clues
   (logbooks, DR-042) and loot; dark interiors need lights.
5. **Getting caught:** below the tide line at high tide → swim to air pockets, dry camps or boats; teammates can rescue;
   respawn at the last dry camp.

## Acceptance criteria
- **AC1:** Tide level is a server value per World following seeded times; clients render the water height from it;
  all gameplay (drowning, cave flooding) is server-side.
- **AC2:** Tide warnings start ≥ 3 min before the water reaches any route, using sound, sky and a HUD tide clock.
- **AC3:** Swimming and diving are movement states in `apply_command()` (T-19) with a breath meter and data values.
- **AC4:** Weapons can't fire underwater; in shallow water, movement is slowed (data) and sound is muffled.
- **AC5:** Air pockets exist in every flooding cave and wreck (generation check); no flooded area is a certain death.
- **AC6:** Wreck interiors are streamed instances; clue items inside use the clue-item system (M3).
- **AC7:** Respawn after drowning: last dry camp; carried items stay in a recoverable cache for 24 real hours.
- **AC8:** Full realism (caustics, underwater fog, bubbles, wet surfaces) on strong phones; the automatic fallback (D-65)
  uses simpler water with the same rules.

## Edge cases
| Case | Handling |
|---|---|
| Players drown repeatedly | Tide clock, rescue, convoy guides; drowning causes tracked to improve warnings |
| Players camp air pockets to ambush | Air pockets are small and limited; ambushes allowed but pockets can't be blocked by a body (push-through) |
| Underwater visibility on budget phones | Higher fog density but clear outlines for players and clues |
| Long dives drain battery | Fallback tier; dive time limits keep sessions short |

## Safety, privacy & owner rules
- Fictional sea creatures; no real disasters referenced.
- D-94: tides and dives create action and timing choices.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** water level system (`game/world/tide.gd`), swim/dive states in `PlayerBody`, wreck instance scenes,
  underwater post-processing per tier.
- **Server:** seeded tide schedule (World service), air-pocket generation check.

## Telemetry
Drowning causes; tide-warning reaction times; dives and wrecks explored; clues found underwater.

## Test plan
- Unit: breath meter; tide schedule determinism; air-pocket presence check across seeds.
- Bot sim: a crew crosses a test shelf through one high tide.
- Frame-budget tests underwater at both tiers.

## Out of scope
Cross-World arenas (DR-044); the vertical city (DR-045).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2: underwater caustics, particles and light shafts; P8: underwater muffled sound.
