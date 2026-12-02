# DR-082 — Vanagiri: a new biome, rafting the gorge and new lives

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 28 — The second Chain | Lead | D | P1 | DR-083 (Chain types, Drift vote), DR-084 (carry-over, cipher), boats D3, climbing DR-025, survival DR-027, streaming W3, DR-081 (bosses) | D-96, D-65, D-94 |

## Story
As a **veteran starting the second Chain (or a newcomer in it)**, I want **a completely new island (Vanagiri: jungle
canyons, rope bridges, river rapids, temple ruins) reached by rafting a gorge under sniper fire, with new lives
(Tracker, Pilot) and a cipher to crack**, so that **the second Chain feels like a new world, not a reset**.

## Why it matters
The second Chain must prove the game can keep growing. A new biome changes how fights look and feel (dense jungle,
vertical canyons, water), and new lives give veterans fresh mastery goals.

## Detailed flow
1. **The Crossing: rafting the gorge.** Crews ride rafts down rapids (2–6 per raft): paddlers steer, others shoot; Syndicate
   snipers on canyon walls; rocks and falls; capsizing means swimming to a ledge.
2. **Vanagiri:** dense jungle (short sightlines, sound matters), canyon walls (climbing, DR-025), rope bridges (choke
   points that can be cut), river towns on stilts, fictional temple ruins with the season's cipher.
3. **New lives:**
   - **Tracker:** reads footprints, broken branches and blood trails (a tracking view showing recent passage for a short
     time), sets traps with warnings;
   - **Pilot:** light aircraft for scouting and supply drops (no guns on aircraft; anti-air from the ground; no-fly storms).
4. **The cipher (DR-084):** inscriptions in an unknown script; glyphs learned over the season from ruins, NPCs and fights.
5. **Bosses:** last Chain's villains (DR-081) hold lairs (e.g. "Wren" raids river towns).

## Acceptance criteria
- **AC1:** Rafts are boat vehicles with river-current forces; paddling inputs from multiple seats combine server-side.
- **AC2:** Capsizing is possible on rocks or explosions; swimmers reach ledges; rafts can be righted by 2 players.
- **AC3:** Jungle foliage hides players at distance but never blocks server hit detection unfairly (foliage is
  non-blocking for bullets with a visibility penalty only; data-defined).
- **AC4:** Rope bridges can be cut (server props with health); cutting drops players into the river, not to death.
- **AC5:** Tracker's tracking view shows server-recorded passage marks for a limited time and range (data).
- **AC6:** Aircraft have no weapons; they can be shot down; scouting reveals map areas for the crew for a short time.
- **AC7:** Vanagiri is built from a jungle kit (CC0/owned assets) as streamed regions; temple ruins are fictional, never real sites.
- **AC8:** Full realism (foliage, water, mist, light shafts) on strong phones; automatic fallback (D-65) with foliage density by tier.
- **AC9:** Newcomers starting in Chain 2 get the same Steps 1–4 onboarding adapted to the current Chain.

## Edge cases
| Case | Handling |
|---|---|
| Foliage too heavy on budget phones | Density by tier; impostor trees far away |
| Aircraft dominate fights | No guns; anti-air; no-fly storms |
| Trapped under a raft | Auto-push out after 2 s |
| Players lost in dense jungle | Map waypoints and a compass; trackers help |

## Safety, privacy & owner rules
- Fictional temples and cultures; no real religious sites.
- D-94: all action. D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** river current field, raft vehicle, jungle kit and regions, tracking view, light aircraft
  (`game/actors/vehicles/plane.gd`), rope bridge props.
- **Server:** Chain type and carry-over (DR-083/084).

## Telemetry
Gorge completion; capsizes; bridge cuts; tracker and pilot use; fps in jungle by tier.

## Test plan
- Unit: raft forces; bridge cut; tracking marks expiry.
- Bot sim: a raft crew descends a test gorge under fire.
- Frame-budget tests in dense jungle.

## Out of scope
Chain rules and the Drift vote (DR-083); carry-over and the cipher's generation (DR-084).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2/P3: dense jungle with real foliage cards, light shafts, river foam; P10: foliage density by tier.
