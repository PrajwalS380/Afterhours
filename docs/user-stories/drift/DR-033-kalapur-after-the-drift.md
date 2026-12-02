# DR-033 — Kalapur after the Drift: changed districts and legends

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 11 — Two islands | Lead | C | P1 | DR-022 (Drift), district states (DR-068), mystery builder M1, World service W1 | D-75, D-65, D-94 |

## Story
As a **settler who stays in Kalapur after the first Drift**, I want **the city to be physically changed (flooded lanes,
cracked tunnels, a collapsed bridge) with new fights and legends hidden in the damage**, so that **home is a new place
worth fighting for, not the leftover of an old season**.

## Why it matters
If Kalapur feels finished, settlers leave and new players start in an empty place. The Drift's damage gives Kalapur new
terrain, new turf and "legends": mysteries with no deadline that reward exploring and fighting.

## Detailed flow
1. **Changed map states:** after the Drift, several districts switch to new variants:
   - **Flooded lanes** in the low Chawl district (boats, waist-deep water fights, rooftop routes);
   - **Cracked tunnels** under the Old City (new underground routes, collapsed sections, ambush spots);
   - **The collapsed sea bridge** (now ferries and a new choke point);
   - **The exposed seabed** at the old harbour (wrecks, temporary at low tide).
2. **Legends:** seeded side mysteries placed in the new spaces (e.g. "a sealed bank vault in a flooded basement", "a
   train that never left the tunnel"). Each legend is a chain: find → fight for → decode, like Clue Hunts, but with no
   season deadline.
3. **Rebuilding as turf:** crews fight for the right to rebuild a damaged district (DR-068 rebuild rights); the
   winner's name goes on it; rebuilt districts unlock new perks.
4. **Settler life:** home-island daily contracts, the police force of Kalapur, local elections (DR-032).
5. **New players** still start in Kalapur (Steps 1–4 unchanged), now in a changed city that shows the World's history.

## Acceptance criteria
- **AC1:** District variants (normal / flooded / cracked / collapsed / rebuilt) are separate streamed scenes built from
  shared kits; the World service decides which variant each district shows.
- **AC2:** Water areas support wading (slower movement through `apply_command()` modifiers) and boats where deep.
- **AC3:** Tunnels are a new underground layer with their own routes, connected to the surface at fixed points.
- **AC4:** At least 3 legends are seeded per World after the Drift, each a find → fight → decode chain solvable via
  the solvability checker (M2).
- **AC5:** Legends have no deadline and can be completed once per crew; rewards are titles, Memory Book entries,
  in-game money and story clues (no power items).
- **AC6:** Rebuild rights follow DR-068; the rebuilt district shows the winning crew's name on a plaque.
- **AC7:** New players' first-night tutorial (DR-007/009) still runs in its fixed instanced version; the live city they
  join afterwards is the changed one.
- **AC8:** Full realism (water, mud, broken concrete, flooded light) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Legends spoiled across Worlds | Seeded per World (locations, answers) |
| Players camp a legend's final location | Legends' final steps spawn per crew instance (a private stage) after the fight step |
| Flooded areas too heavy on budget phones | Simplified water shader; fewer reflections |
| A crew never wins rebuild rights | Rights rotate if a winner doesn't build within a week |

## Safety, privacy & owner rules
- Fictional damage in a fictional city; sensitive wording reviewed.
- D-94: every new space is for action (fights, routes, legends).
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** district variant scenes; water volumes; tunnel layer; legend interactables using the clue-item
  system (M3) and the decode UI.
- **Server:** legend seeds and states (mystery builder, M1/M2), district states (DR-068).

## Telemetry
Settler population; legend starts and completions; rebuild contests; flooded-area fights.

## Test plan
- Variant switch test (World state → scene); legend chain sim with bots; solvability checks for legend seeds in CI.
- Frame-budget tests for flooded districts at both tiers.

## Out of scope
Two-island travel (DR-031); elections (DR-032); event calendar and rebuild rules (DR-068).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: flood lines on walls, mud decals, broken concrete, water that reflects neon.
