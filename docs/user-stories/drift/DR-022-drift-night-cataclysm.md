# DR-022 — The Drift night: the cataclysm set piece

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 8 — Great Mystery endgame and the first Drift | Lead | C | P0 | DR-023 (accusation and scheduling), DR-024 (history), crash-safe Drift event C1, World service W1, LAST CALL (built), world streaming W3 | D-72, D-65, D-94 |

## Story
As a **player in a World whose Great Mystery was just solved**, I want **to fight through a city-wide LAST CALL and
then live through the quake, the sea pulling back and a mountain range rising between Kalapur and the next island**,
so that **I was there for the night the world changed, and I'll tell people about it**.

## Why it matters
The Drift is the signature moment of the game: the World's shared climax and the doorway to the next island. It has
to feel enormous, work for thousands of players at once, and never break, because it happens once per World.

## Detailed flow
1. **Countdown (days before, DR-023):** the Drift is scheduled for a weekend night. The city reacts in the run-up:
   tremors that knock items off shelves, birds leaving, the tide acting strange, the Fort clock's hands shaking.
2. **The last night of Kalapur (city time 8 PM–3:17 AM):** a normal but heightened night: every crew tries to finish
   business (final heists, settling wars, grabbing loot to carry: carry limits apply, DR-030).
3. **3:17 AM — the final LAST CALL across all of Kalapur:** every district's match server runs LAST CALL at once;
   extraction points are the high ground (the Fort, the towers, the hills).
4. **The cataclysm (~4 min, playable):**
   - The quake hits: buildings sway, glass rains, roads crack; players keep control and must reach high ground.
   - The sea pulls back from the coast, exposing the seabed and old wrecks.
   - Cliffs split and the **Himavat Range rises** between Kalapur and the horizon: rock walls tearing up through the
     sea, snow peaks forming in the clouds.
   - Players who reach the high ground see it from there; players caught below must climb out (no death: the event
     can't wipe characters; falls lead to a rescue spawn).
5. **Dawn:** a silent wide shot of the new range from the Fort. Everyone present gets a unique Memory Book entry
   ("I was there") with a seeded detail of where they stood. → the Crossing opens (Step 9).

## Acceptance criteria
- **AC1:** The Drift runs as a **crash-safe event** (C1): a server-driven sequence of numbered steps; any server can
  restart and resume at the current step.
- **AC2:** All district match servers start the final LAST CALL within 5 s of each other using the World clock.
- **AC3:** During the cataclysm the player is always in control (no long cutscene); camera shake respects reduced motion.
- **AC4:** The event can't kill a character permanently; falls or crushes lead to a rescue spawn on high ground with
  carried items intact.
- **AC5:** The range rising is a precomputed, streamed animation (rock meshes + vertex animation + particles), not
  real-time physics, so every phone shows the same thing.
- **AC6:** Players who are offline during the Drift get a recap film made from server data and an "After the Drift"
  arrival scene on next login; they lose nothing except the "I was there" title.
- **AC7:** Memory Book "I was there" entries are created for every player online in Kalapur during the cataclysm, with
  their position recorded.
- **AC8:** After the event the World service switches Kalapur to its "after the Drift" map state (DR-033) and opens
  the Crossing (DR-026).
- **AC9:** Full realism (volumetric dust, water receding, lighting) on strong phones; the automatic fallback (D-65)
  keeps the same beats with lighter effects; budget phones hold the normal 30 fps target (GFX-003) and never drop below 25 fps even at the peak moments.
- **AC10:** Load: the event is tested with the expected peak (from B-39) of concurrent players per World.

## Edge cases
| Case | Handling |
|---|---|
| A server crashes during the cataclysm | Resume from the last step; clients replay the current step from its start |
| Player connects mid-event | Joins the current step at a safe high-ground spawn |
| Phone overheats | Thermal check lowers the tier for the event; audio and story continue |
| Players try to exploit (stay below for "secret loot") | No loot below; the seabed reveal is for the Crossing, not this night |
| Real-world quake news in India | Event wording reviewed; the owner can postpone the Drift (admin switch) |

## Safety, privacy & owner rules
- A fictional disaster in a fictional place; no real cities named in destruction; sensitive timing can postpone it.
- Photosensitivity: flash limits, reduced-motion path.
- D-94: the player acts throughout (fight, run, climb); the dawn shot is short and ends with a button.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** `game/events/drift/` set piece (precomputed range rise, water recede shader, camera cues),
  `DriftEventClient` that follows server step numbers.
- **Server:** World-service Drift sequence (C1) driving match servers; step state saved after each step.
- **Assets:** a mountain-rise animation baked from heightmaps (text-driven pipeline, CC0 rock textures).

## Telemetry
Attendance; % reaching high ground; rescue spawns; fps during the event by device class; recap views for missed players.

## Test plan
- Headless: the step machine runs end to end with a simulated crash at every step (resume test).
- Bot load test with many clients across district servers (scaled per B-39).
- Screenshot sequence of key beats at both tiers.

## Out of scope
Accusation and scheduling (DR-023), history (DR-024), the Crossing systems (DR-025 to DR-027).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P6/P2: the quake uses real camera-relative shake curves, dust volumes, falling glass decals and a precomputed rock rise lit by the storm.
