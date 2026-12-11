# SYS-W11 — City life: crowds, traffic and the local train

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W11 (vision §19.3) | Lead | B | P1 | SYS-W3 streaming, SYS-W4 districts, BotBrain patterns (built) | D-60, D-65 |

## Story
As a **player walking through Kalapur at night**, I want **people under umbrellas, auto-rickshaws and buses in the
rain and a local train rattling past**, so that **the city feels alive, not empty**.

## Why it matters
Empty streets are the fastest way to look unrealistic (realism plan P3/P5). Crowds and traffic also give cover,
witnesses (DR-059) and disguise later (D4).

## Detailed flow
1. **Crowds:** simple NPC pedestrians on sidewalk lanes, density by district and night phase; they react to gunfire
   (run, duck) and come back later.
2. **Traffic:** cars, autos and buses on lane splines with junction rules; they stop for players and react to crashes.
3. **Train:** the local train runs on a fixed timetable along the rail line; players can ride it between stations.
4. Everything is **client-side ambient** except the train and any vehicle a player can use, which the server owns.
5. Density scales by quality tier; budget phones get fewer, simpler NPCs (impostor crowds in the distance).

## Acceptance criteria
- **AC1:** No NPC can be farmed: killing pedestrians gives nothing and raises Heat (DR-017) in Stage B.
- **AC2:** Frame budget held on mid-range phones with crowds on (GFX-003).
- **AC3:** Train timetable is identical for all players (server time); riding is server-authoritative.
- **AC4:** Fictional vehicle models and liveries only.

## Edge cases
| Case | Handling |
|---|---|
| NPC blocks a doorway | NPCs yield and walk around players |
| Gunfight in a crowd | Crowd flees; bullets hit NPCs (ragdoll off on low tiers), counted for Heat |

## Safety, privacy & owner rules
No graphic violence against civilians as a feature; blood setting applies (CBT-017).

## Tech notes
`game/world/life/` (`crowd.gd`, `traffic.gd`, `train.gd`); MultiMesh + animation baking for crowds.

## Telemetry
NPC count per tier, frame impact, train rides.

## Test plan
Perf capture in CI on the hero scene with crowds; train timing test online.

## Out of scope
Drivable vehicles (SYS-W12); disguise and suspicion (DR-040, D4).

## Gap plan (2026-12-11, D-1173)
Built: traffic and the local train (D-1165, D-1166). **Still to build:** stations on the line; get on and off only at stations; the ride is a short scene, not free roam. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (D-1185, L-147):** Sodium Bay station in front of the Night Market, the train stopping there on the shared timetable, boarding only while its doors are open, and the ride as a short scene (calls at Harbour Road, back to Sodium Bay). Still later: more stations and server-owned rides with the free-roam city (SYS-W3/W4).
