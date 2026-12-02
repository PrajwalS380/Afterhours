# DR-028 — Arrival in Al Sahra: desert, sandstorms, highways and the land rush on the ground

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 10 — Al Sahra | Lead | C | P0 | DR-029 (claims), DR-030 (carry-over, caravans), Al Sahra map C9, vehicles W12, world streaming W3, DR-020 (new lives) | D-74, D-65, D-94 |

## Story
As a **player coming down the far side of the mountains**, I want **to arrive in a huge new desert city at night,
race to plant my crew's flag, and fight in sandstorms, on highways and across dunes**, so that **the new island feels
like a fresh land rush with new ways to fight**.

## Why it matters
Al Sahra is the reward for the Crossing and the first proof that the world grows. Its first nights must be the biggest,
most chaotic battles so far, with new terrain (dunes, highways, towers) and new lives (smuggler, scout, treasure hunter).

## Detailed flow
1. **Arrival:** from the summit (Step 9) a descent road leads down into Al Sahra at night: desert wind, highways of
   light, a gold souk, glass towers, old forts on the dunes. The Memory Book records "First night in Al Sahra".
2. **The land rush on the ground (systems in DR-029):** control points glow on the map; crews race there by vehicle
   or on foot; planting a flag takes 60 s of holding the point under fire.
3. **Desert fighting:**
   - **Dunes:** long sightlines for marksmen; sand slows movement uphill; footprints in sand reveal paths for a while.
   - **Highways:** high-speed chases with vehicles; ramming; shooting from passenger seats.
   - **Towers:** vertical fights in glass towers (elevators as choke points; rooftops for snipers).
   - **The souk:** dense lanes, close quarters, rooftops linked by planks.
4. **Sandstorms:** seeded storms roll in: visibility drops, vehicles take damage, convoys can hide; scouts' drones and
   falcons can still see shapes in the storm.
5. **Heat (story weather):** long trips in the open desert need water; running dry slows stamina recovery (same
   survival system as DR-027 with desert values).
6. **New lives in action:** Smuggler (caravans across the desert), Scout/Falconer (drones and birds for recon, marking
   enemies for the team), Treasure hunter (ruins under the dunes, revealed by storms).

## Acceptance criteria
- **AC1:** Al Sahra is a separate streamed region (W3); arriving loads it without a loading screen longer than 10 s on
  reference phones (the descent hides streaming).
- **AC2:** Control points from DR-029 appear on the map and in the world with clear ownership colours.
- **AC3:** Planting a flag requires holding the point for a data-set time with contest rules (timer pauses while
  enemies are on the point).
- **AC4:** Sand slows uphill movement and leaves footprints visible for a data-set time; all through `apply_command()` modifiers.
- **AC5:** Vehicles work on highways with ramming and passenger shooting; drivers can't shoot.
- **AC6:** Sandstorms are server weather (seeded), reduce visibility and damage vehicles over time; scout drones show
  silhouettes inside storms.
- **AC7:** Desert water uses the survival system with desert values (data); water sources (oases) are shown on the map.
- **AC8:** New lives have at least one action each in Al Sahra (caravan run, recon mark, ruin dig) linked to DR-020 ranks.
- **AC9:** Long view distances use impostors/LOD for dunes and towers; heat shimmer and sand particles follow quality tiers.
- **AC10:** Full realism (sand, heat shimmer, glass towers at night) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Everyone arrives at the same time and the server overloads | Arrivals are spread by camp groups (B-39 capacity plan); district servers split the island |
| Long sniper fights stall a point | Point timers and a shrinking safe ring around contested points after 10 min |
| A storm hits during a flag plant | The plant continues; storms favour attackers' approach |
| Low-end phone with long view distance | View distance follows the tier; distant players as markers |
| Players stuck in sand dunes | Unstuck by climbing (no soft-locks); vehicles can be pushed out by teammates |

## Safety, privacy & owner rules
- A fictional desert city and fictional factions; no real countries or religions represented.
- D-94: arrival is immediately active (the rush); no idle sightseeing beats.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** Al Sahra region scenes (districts as streamed chunks), desert movement modifiers, sandstorm client
  rendering, scout drone (`game/actors/drone.gd`), ruin dig interaction.
- **Server:** claims and points (DR-029), weather seeds, carry-over and caravans (DR-030).

## Telemetry
Arrival times; points planted per crew; fights by terrain type; storm deaths; life actions per new life.

## Test plan
- Streaming test: arrive from the descent with a scripted player; measure load hitches.
- Bot sim of a land-rush night on a test district with 6 crews.
- Frame-budget tests at long view distance at both tiers.

## Out of scope
Claim rules and limits (DR-029); carry-over and caravans (DR-030); elections (DR-032).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2: desert heat shimmer, real sky and sun angle at dusk, sand blowing over roads; P3: photoscanned sand, rock and old-fort materials.
