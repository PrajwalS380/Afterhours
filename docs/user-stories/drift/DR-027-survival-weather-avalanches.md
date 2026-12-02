# DR-027 — Survival: cold, oxygen, injuries, weather and avalanches

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 9 — The Crossing | Lead | C | P0 | DR-025, DR-026 (camps), weather engine C4, avalanches C5, inventory (built), medics (lives) | D-73, D-65, D-94 |

## Story
As a **player on the mountain**, I want **body heat, oxygen, stamina and injuries that matter, storms I can read and
fight in, and avalanches that gunfire can trigger**, so that **surviving the Crossing is a real challenge where gear,
teamwork and timing beat raw aim**.

## Why it matters
Survival pressure changes how fights happen: you can't carry everything (guns or oxygen?), a whiteout makes sound
matter, and one loud shot can bury a pass. It gives medics, cooks, radio operators and guides a real job.

## Detailed flow
1. **Body heat:** a heat meter falls with altitude, wind, wet clothes and night; rises with fire, shelter, warm
   clothes, hot food. Low heat → shaking aim, slower hands; very low → frostbite.
2. **Oxygen:** above altitude bands, oxygen drains stamina recovery; oxygen bottles extend it; staying high too long
   causes dizziness (screen edge blur, slower aim).
3. **Stamina:** sprinting and climbing drain it; resting restores; hunger lowers the maximum.
4. **Injuries:** frostbite (slower reload), sprained ankle (slower climb), fractured arm (can't climb until treated);
   **healed at camps by medics** or slowly with kits.
5. **Weight:** carried weight affects stamina drain and climb speed; players choose: weapons or survival gear.
6. **Weather engine:** seeded storms move across routes; camps get **radio forecasts**; whiteouts cut visibility to
   meters (fights rely on sound and **thermal flares**); storms ease if a World's Crossing takes too long.
7. **Avalanches:** certain slopes are marked as unstable; explosions, heavy gunfire or weather can trigger them; they
   sweep down set channels, bury players (dig out within 30 s or by a teammate) and reshape the path for that night.

## Acceptance criteria
- **AC1:** Heat, oxygen, stamina, hunger and injury values live on the server character state and are sent in snapshots;
  effects apply through the movement and weapon systems (no client-only effects that change gameplay).
- **AC2:** All rates and thresholds are data (a survival config like `last_call_config.gd`), tuned by sims.
- **AC3:** Warm clothes, fire, shelter and food measurably change heat recovery; wet state comes from snow, rain and water.
- **AC4:** Oxygen bands depend on map altitude; bottles are inventory items with a duration.
- **AC5:** Injuries have clear HUD icons and one-line effects; medics heal them faster than kits.
- **AC6:** Weather is server-driven (seeded per World) and the same for all players in an area; forecasts at camps
  predict the next 2 in-game hours with 80% accuracy.
- **AC7:** In a whiteout, visibility drops but sound indicators (built) stay; thermal flares reveal heat signatures
  for 10 s in a radius.
- **AC8:** Avalanches only happen on marked slopes, follow precomputed channels, warn with a rumble 3 s before, and
  bury rather than instantly kill; dig-out works solo (30 s) or faster with a teammate.
- **AC9:** Respawn after death: at the last camp with carried gear left in a stash at the death spot for 24 real hours.
- **AC10:** Offline mid-Crossing: the character rests safely in the last camp.
- **AC11:** Full realism (blowing snow, frost on lenses, breath, volumetric storms) on strong phones; automatic
  fallback (D-65) with the same gameplay rules.

## Edge cases
| Case | Handling |
|---|---|
| Players die repeatedly to cold | Guides and convoys (DR-026); camp warnings; the Crossing eases over time |
| Avalanche griefing (burying other crews on purpose) | Allowed as a tactic on marked slopes; never on safe camp areas or the summit window |
| Storms make fights impossible | Whiteouts last minutes, not hours; storms are forecast |
| Battery and heat on phones in big storms | Particle caps; battery saver |
| A medic farms healing | Healing XP capped per patient per real day |

## Safety, privacy & owner rules
- Survival is challenging but fair: warnings and forecasts always exist.
- D-94: survival is action (gear choices, fires, rescues); camps are bases, not lounges.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** `SurvivalState` component on the server character; `survival_config.gd`; `WeatherClient` that
  renders server weather; avalanche channels as map data with baked slide animations.
- **Server (World service):** weather seeds and schedules per World (C4).

## Telemetry
Deaths by cause; time in danger states; forecast use; avalanche triggers and burials; injuries treated by medics.

## Test plan
- Unit: heat/oxygen/stamina math; injury effects on movement and reload.
- Sim: a bot crew crosses a test route in a storm; avalanche trigger and dig-out.
- Frame-budget test in a whiteout at both tiers.

## Out of scope
Climbing and ropes (DR-025); routes, camps, convoys, guides (DR-026).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2/P6: blowing snow, real snow accumulation on characters, avalanches with baked snow-slide motion and particles; P8: wind, muffled hearing in storms.
