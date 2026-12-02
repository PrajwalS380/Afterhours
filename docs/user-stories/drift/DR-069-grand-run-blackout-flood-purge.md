# DR-069 — The Grand Run, the Blackout, the Flood and the Purge

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 23 — City-wide war nights | Lead | B (Blackout) → C (Grand Run, Purge) → D (Flood) | P1 | DR-068 (calendar, district states), DR-019 (races), DR-039 (Syndicate squads), water D2, power cuts (built) | D-89, D-94, D-65 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** the Blackout (Stage B) uses current bots; Syndicate squads (DR-039, Stage C) are added later.

## Story
As a **player in a living city**, I want **city-wide event nights (an illegal race through every district, a 40-minute
blackout when every vault is vulnerable, a monsoon flood, and a Syndicate Purge that takes districts)**, so that
**some nights turn the whole city into one battlefield with a big prize**.

## Why it matters
Event nights make the city the main character and give every type of player a role (racers, fighters, rescuers,
police). Each event reuses systems already built, so they're affordable.

## Detailed flow
1. **The Blackout (Stage B, cheapest first):** the power grid fails for 40 minutes: street lights, cameras and
   alarms go off (the built power-cut system, city-wide). Every vault is attackable without alarms; police go to full alert;
   flashlights and night vision matter.
2. **The Kalapur Grand Run (Stage C):** a city-wide illegal race (25–35 min, 8–12 checkpoints) through live traffic;
   rivals may ram and shoot; police set roadblocks and send a helicopter; checkpoints hide clues; the winning crew gets
   a district perk for a week.
3. **The Syndicate Purge (Stage C):** Syndicate squads (DR-039) seize 3 districts; crews and police must push them out
   within 60 minutes or those districts lose perks for a week.
4. **The Monsoon Flood (Stage D):** water rises in low districts: boat chases, rooftop rescues under fire, looters,
   police fighting looters, a Syndicate vault floating in the current; routes change for a week.
5. **Choices in every event:** chase the prize, rescue (reputation), loot (money, Heat) or hunt busy rivals.

## Acceptance criteria
- **AC1:** Each event is a scheduled World event (DR-068) with server-driven steps, warnings and a defined duration.
- **AC2:** Blackout turns off lights, cameras and alarms in affected districts using the existing power-cut system; alarms
  can't trigger during it.
- **AC3:** Grand Run supports up to 40 racers across districts using race mode (DR-019) with checkpoints over district
  boundaries (server hand-over, DR-031 rules).
- **AC4:** Purge districts are captured by Syndicate squads; recapture is control-point based; failure applies
  the perk penalty through the World service.
- **AC5:** Flood raises water in marked low districts using the tide/water system (D2); rescue targets (NPCs under fire)
  give reputation and money.
- **AC6:** Every event offers at least 3 roles (racer/fighter/rescuer/police/looter) with rewards.
- **AC7:** No ceasefire during events; wars continue (D-94).
- **AC8:** Events pause automatically if an admin flags a real-world disaster (DR-068 switch).
- **AC9:** Full realism on strong phones; automatic fallback (D-65); particle caps for rain/flood/fire.

## Edge cases
| Case | Handling |
|---|---|
| A siege is scheduled during an event | The siege continues inside the event (harder, legendary) |
| Racers block checkpoints | Ghosting near checkpoints for 2 s |
| Players ignore the Purge | Perk penalties affect everyone in those districts |
| A blackout lets one crew rob every vault | Each vault can be robbed once per blackout; cooldowns per target (DR-056) |

## Safety, privacy & owner rules
- Fictional events; real-disaster pause switch; sensitive wording reviewed.
- D-94: everyone plays; no spectator stands.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** event controllers per type (`game/events/blackout.gd`, `grand_run.gd`, `purge.gd`, `flood.gd`), reusing
  power cuts, race mode, squads and water.
- **Server:** calendar, district states and penalties (DR-068).

## Telemetry
Participation per event; role split; outcomes; fps; incidents.

## Test plan
- Event sims with bots for Blackout and Purge in CI; Grand Run sim with bot racers across two district servers.
- Unit: event step machines; pause switch.

## Out of scope
The Lamps night (DR-067); calendar and district states (DR-068).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2/P6: blackout darkness that is truly dark (flashlights cast real shadows), flood water physics on props.
