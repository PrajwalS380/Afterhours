# DR-046 — The Final Night

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 16 — The end of the Chain | Lead | D | P0 | DR-047 (the ending vote and outcome), DR-048 (Legend World), crash-safe events C1, sieges (DR-052), LAST CALL (built), DR-080 (Syndicate Board) | D-80, D-65, D-94 |

## Story
As a **player in a World reaching the end of its Chain**, I want **a Final Night where every island fights at once:
the storm-island siege, LAST CALL on every island, and my faction's final objective**, so that **the story we built
together for years ends with the biggest night the game has ever had**.

## Why it matters
An ending makes everything before it matter. The Final Night must include every player (veterans, newcomers, every
faction), be impossible to miss without a recap, and leave each World with a different, earned ending.

## Detailed flow
1. **Run-up (one week):** the storm around the Syndicate's island weakens; the final Crossing through the storm opens;
   factions (Resistance, Syndicate, independent crews) prepare; the ending vote (DR-047) runs during the week.
2. **The Final Night schedule (announced ≥ 7 days ahead, a weekend):**
   - **8 PM–midnight:** faction objectives on every island (sabotage, defence, convoys to the storm island).
   - **Midnight–3 AM: the final siege** of the Syndicate's island: multiple siege servers (DR-052) for the outer
     defences, the harbour, the archive and the engine at the island's heart.
   - **3:17 AM: LAST CALL across every island at once** (every district server).
3. **Roles for everyone:** veterans lead assaults; newcomers get defence, convoy and support roles with real
   objectives; police keep order on the home islands; Syndicate members (Board) lead the other side.
4. **The ending:** the World's outcome (DR-047: stop / control / let it run) plays out as a live event: the engine
   stops, is taken over, or tears free; every island reacts.
5. **Epilogue:** a dawn on every island; "I was there" Memory Book entries; legacy titles; the World becomes a
   Legend World (DR-048) and the next Chain opens the same night.

## Acceptance criteria
- **AC1:** The Final Night is a crash-safe event (C1) with numbered steps; every server resumes from the current step.
- **AC2:** Every online player in the World gets a meaningful objective matching their faction, island and level
  (no one is idle).
- **AC3:** The final siege runs across several match servers with linked objectives (outer, harbour, archive, engine),
  each up to the siege cap tested in DR-052.
- **AC4:** LAST CALL starts on every island within 5 s of 3:17 AM city time.
- **AC5:** The ending event plays the outcome stored by DR-047; three distinct ending sequences exist.
- **AC6:** Players who can't attend get a recap film and replay files the next day, keep all legacy except "I was there".
- **AC7:** Capacity is load-tested (B-39 model) and moderators are scheduled on duty (ops checklist).
- **AC8:** Full realism (storm, the engine, every island at night) on strong phones; automatic fallback (D-65); budget phones hold the normal 30 fps target (GFX-003)
  and never drop below 25 fps even at the peak of the siege.
- **AC9:** The Syndicate side is played by real Syndicate players and squads (DR-039), never by forcing players into a faction.

## Edge cases
| Case | Handling |
|---|---|
| A server crashes during the final siege | Resume at the saved step; objectives keep progress |
| Too many players for siege servers | Overflow into linked objective servers (convoys, home-island defence) with equal rewards |
| One faction is far stronger | Objectives scale; the ending vote and siege are combined (DR-047), so the fight matters but doesn't alone decide |
| Players outside India's time zone | The Final Night time is set for the World's main region; recaps for others |

## Safety, privacy & owner rules
- Moderators on duty; extra reporting capacity.
- D-94: everyone plays; recaps only afterwards.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** Final Night event scripts per island, storm-island maps, ending sequences (three variants), engine set piece.
- **Server:** event steps and outcome in the World service; linked siege servers.

## Telemetry
Attendance; objective participation by player type; fps; crashes; ending outcome per World.

## Test plan
- Step-machine resume tests with forced crashes.
- Bot load test across linked servers.
- Each ending sequence plays end to end in a headless test.

## Out of scope
The vote and outcome logic (DR-047); Legend Worlds and carry-over (DR-048).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2/P6: storm, rain and the engine set piece using every realism system at once.
