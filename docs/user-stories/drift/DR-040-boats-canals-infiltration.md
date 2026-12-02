# DR-040 — Port Verona: boats, canals and masked-ball infiltration

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 14 — Port Verona | Lead | D | P0 | Vehicles W12 (boats D3), NPC crowds W11, disguise/suspicion D4, DR-041 (families, hidden faction), DR-042 (clue types) | D-78, D-65, D-94 |

## Story
As a **player in Port Verona**, I want **to move, fight and escape on canals by boat, and to infiltrate palace masked
balls in disguise where guards notice how I behave**, so that **the third island plays like a city of power and secrets,
not just another battlefield**.

## Why it matters
Port Verona's identity is water and intrigue. Boats change chases and fights; disguise missions give a new skill
(social stealth) that rewards clever players, and every mission can turn into a firefight if it goes wrong.

## Detailed flow
**Boats and canals**
1. Boat types: **speedboat** (fast, loud, 2–4 seats), **canal boat** (slow, quiet, cover), **water taxi** (NPC, can be hijacked).
2. **Canal locks** open and close on timers (server objects); bridges are choke points; **tide levels** change which
   canals are passable and the clearance under bridges.
3. **Fighting on water:** passengers shoot; drivers steer; boats take damage and sink (swim to shore); ramming works.
4. **Chases:** canals, under bridges, through markets on the water; police boats chase in Stage D.

**Masked-ball infiltration**
1. **Get in:** forged invitations (crafted or stolen), a disguise outfit (from the clothing shop or found), or a service
   route (waiter, musician's crew, guard uniform).
2. **Blend:** NPC guards have a **suspicion meter** per player: running, carrying a visible weapon, staring at guards,
   entering restricted rooms, or being seen with a known enemy raises it; walking with crowds and acting the role lowers it.
3. **Objectives:** find a person by their behaviour (seeded tells), steal a document, plant a recording device, copy
   a family ledger.
4. **Exit:** quiet exit (walk out), or if exposed, the alarm rings: guards attack, doors lock and the mission becomes a
   firefight out to the canals and a boat escape.

## Acceptance criteria
- **AC1:** Boats are server-authoritative vehicles with simple buoyancy and water drag; drivers can't shoot; passengers can.
- **AC2:** Canal locks and tides are server timers (seeded per World); clients show countdowns at locks and tide marks on the map.
- **AC3:** Sunk boats leave players swimming (slow, no weapons) to the nearest shore or boat.
- **AC4:** Suspicion is server-side per guard group; it rises and falls from defined actions (data table) and is shown
  to the player as an eye icon with a fill level.
- **AC5:** At least 3 entry methods and 3 objective types exist per masked ball; seeds change which guests, rooms and
  tells are used.
- **AC6:** Exposure switches the mission to "loud" with locked doors, guard attack and an escape route; failing quietly
  isn't the end.
- **AC7:** Disguises can't copy another player's name or face (impersonation rule D-100); the reporting/blocking
  identity is never hidden by a mask.
- **AC8:** Masked balls are missions with objectives, not open social rooms: there's no dancing activity, no sitting
  areas with rewards, and the mission has a time limit (D-94).
- **AC9:** Full realism (water reflections, palace interiors, candlelight, fog) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Boat fights too hard on small phones | Assisted steering option; the HUD editor (built) |
| Players block a canal with boats | Boats drift free after 60 s idle; locks push them |
| Exposed instantly on purpose to farm loud fights | Loud missions pay less than quiet ones |
| Real players inside the ball griefing (blocking doors) | Guards remove troublemakers; reports work |

## Safety, privacy & owner rules
- Impersonation rules; masks never hide report/block identity; all safety tools work in missions.
- D-94: the ball is an infiltration mission, not a party.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** boat vehicles (`game/actors/vehicles/boat.gd`), lock and tide objects, `SuspicionSystem` on the server,
  palace maps with restricted zones, NPC guest crowd using the crowd system (W11).
- **Server:** family and faction links (DR-041), clue content (DR-042).

## Telemetry
Boat use and sinkings; lock/tide-related deaths; infiltration success quiet vs loud; entry methods used.

## Test plan
- Unit: suspicion rules; lock timers; buoyancy stability.
- Bot sim: a bot crew attempts a ball (quiet path script) and a loud fallback.
- Frame-budget tests on canals at both tiers.

## Out of scope
Family reputation and the hidden faction (DR-041); new clue types (DR-042).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: water with real reflections and wakes; P7: guards with believable suspicion behaviour.
