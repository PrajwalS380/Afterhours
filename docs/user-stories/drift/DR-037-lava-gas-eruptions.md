# DR-037 — Lava, gas and eruptions: the Ashfall Rift

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 13 — The second Drift and the Ashfall Rift | Lead | D | P0 | Survival system DR-027 (heat swapped in), weather engine C4, crash-safe events C1, DR-038 (truces, difficulty), DR-039 (Syndicate squads), streaming W3 | D-77, D-65, D-94 |

## Story
As a **player crossing the Ashfall Rift**, I want **moving lava rivers, toxic gas pockets, ash storms, collapsing lava
tubes and eruptions that reshape routes**, so that **the second Crossing is a completely different, deadlier
challenge than the snow: fire instead of ice**.

## Why it matters
The second Crossing must feel bigger and different, or the Chain feels repetitive. Lava and gas change positioning,
routes and fights; the tube maze creates the deadliest ambush terrain in the game.

## Detailed flow
1. **The second Drift (from DR-022's engine):** the desert splits; fire rises from the cracks; ash turns the sky red;
   Al Sahra slides toward a volcanic chain.
2. **Lava rivers:** flow along **server-seeded paths that change every few hours**; touching lava is lethal; heat near
   lava drains the heat meter in reverse (overheating: slower stamina recovery, blurred vision at extremes).
3. **Gas pockets:** invisible except for heat shimmer, a hiss and a yellow tint at close range; masks with **filters**
   that run out; scouts can mark gas on the map.
4. **Ash storms:** visibility collapses; electronics (drones, scopes) glitch; sound carries further.
5. **Lava tubes:** a maze under the rift; the fastest route and the deadliest: no sky, ambush tunnels, sections that
   **collapse** after eruptions (warnings: rumble, falling dust).
6. **Eruptions:** scheduled and random; reshape routes, destroy camps, **uncover rare minerals** (crafting heat shields,
   better filters: survival gear only, never weapon power).
7. **Warnings:** every lava path change gives **60 s** of warning (rumble, glow, HUD), and escape routes always stay open.

## Acceptance criteria
- **AC1:** Lava paths are server-seeded splines per World updated on a schedule (data); clients render flows from the
  server state; contact damage is server-side.
- **AC2:** Path changes always give ≥ 60 s warning, and a reachability check guarantees at least one escape route from
  every reachable position (checked at generation).
- **AC3:** Gas pockets are server volumes; masks and filters are inventory items with a duration; the mask's state is
  shown on the HUD.
- **AC4:** Heat (overheating) reuses the survival system with Rift values (data config).
- **AC5:** Ash storms reduce visibility and add scope/drone glitches; sound indicators still work.
- **AC6:** Tube collapses only happen after an eruption and only in marked sections, with a 10 s warning.
- **AC7:** Eruptions are crash-safe server events (C1) and destroy camps in their radius (camp contents go to a
  recoverable cache, not deleted).
- **AC8:** Minerals unlock survival crafting only; no weapon damage upgrades.
- **AC9:** **Photosensitivity:** eruption flashes capped (no more than 3 flashes per second, low red saturation flashes);
  a "reduce flashing" setting removes flashes.
- **AC10:** Full realism (lava glow, heat haze, ash particles) on strong phones; automatic fallback (D-65) with the same rules.

## Edge cases
| Case | Handling |
|---|---|
| A player is trapped by a lava change | The reachability rule prevents true traps; if a bug traps someone, a rescue teleport after 30 s with a report |
| Players lure enemies into lava | Allowed as tactics |
| Gas pockets camped by snipers | Gas spreads slightly over time; masks run out for campers too |
| Phones overheat in heavy lava scenes | Particle caps; thermal fallback |

## Safety, privacy & owner rules
- Photosensitivity rules (AC9); reduced-motion support for shakes.
- D-94: hazards create action and choices; no idle survival waiting.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** `game/world/hazards/lava.gd` (spline flows, damage volumes), gas volumes, ash storm rendering through
  the weather client, tube maze maps with collapsible sections.
- **Server:** seeded hazard schedules in the World service; reachability check at generation (shared with B's checker style).

## Telemetry
Deaths by hazard; warnings seen before deaths; tube vs surface route use; eruption impacts; filter usage.

## Test plan
- Unit: spline update and damage; warning timings; reachability check on generated layouts (thousands of seeds in CI).
- Bot sim: a crew crosses a test rift with path changes.
- Flash-rate check in the eruption effect (automated frame-luminance test).

## Out of scope
Truces and difficulty (DR-038); Syndicate squads (DR-039).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2: lava as an emissive flow lighting the area, heat haze, ash particles; photosensitivity limits stay.
