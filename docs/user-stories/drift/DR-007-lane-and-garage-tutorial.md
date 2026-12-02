# DR-007 — The lane and the garage: learning to move and fight inside the story

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 3 — First night | Lead | A | P0 | DR-004, movement CBT-001 (built), weapons/cover (built), bots (BotBrain, built), DR-008 (progress) | D-67, D-65, D-94, T-19, T-21, D-200 |

## Story
As a **new player stepping out into the wet lane**, I want **to learn moving, sneaking, vaulting, shooting, reloading
and using cover by doing them in a tense story moment**, so that **I'm ready for real players without ever reading a
tutorial screen**.

## Why it matters
Most players quit shooters in the first minutes because tutorials feel like homework or because the first real match
crushes them. We teach everything inside the story, adjust to how the player is doing, and make sure nobody is bored
or overwhelmed.

## Detailed flow
1. **The lane (~1 min): move, look, sprint, crouch, vault, slide.**
   - Rain, puddles, a stray dog. The phone buzzes: *"Docks. Before 4. Stay off the main road."*
   - Glowing wet **footprints** lead the way (fade once the player moves well).
   - A **police searchlight** sweeps a wall: crouch-walk under it (if seen: a whistle, the light follows for 3 s and
     the player hides behind a cart; no fail).
   - **Vault** a broken wall, **slide** under a half-open shutter, **sprint** across the main road between headlights.
   - Each move shows its control **once**, as a small glowing hint on the button itself, only if the player hasn't
     used it within 5 s of needing it.
2. **The garage (~2 min): weapons, aim, shoot, reload, cover.**
   - A hidden stash behind a loose panel: first pistol (fictional model), ammo, a light vest. Picking up shows
     equip / reload on the HUD.
   - Two men arrive looking for "the one from the chawl". They're real bots (BotBrain) tuned for the tutorial: they
     shoot back, but slowly, and they announce themselves.
   - The player learns cover (crouch behind a car; the cover hint appears when shots hit near them), aim (light aim assist, only in this offline
     tutorial fight; never in matches with other players, D-200), fire and reload (the gun runs dry on purpose in the first fight).
   - If the player goes down: no game over. Meera's voice on the phone: *"Get up. Now."* The player recovers at 30%
     health and the bots back off for 5 s.
3. **The adaptive tutor runs throughout:** it measures accuracy, time to vault, damage taken and hesitation, and adjusts:
   - struggling → slower enemies, more cover, a third hint, more health;
   - skilled → faster enemies, one more enemy, fewer hints, a short skippable path.
4. Leaving the garage leads to **Meera** (DR-009 continues).

## Acceptance criteria
- **AC1:** All movement uses `PlayerBody.apply_command()` and InputCommand (T-19); the tutorial adds no movement code.
- **AC2:** Enemies are BotBrain bots producing InputCommands (T-21) with a "tutorial" tuning profile; no scripted
  hit-scan cheats.
- **AC3:** Each control hint appears at most once per control, only when the player hasn't used it in time, and is
  shown on the control itself (no text pop-up screens).
- **AC4:** The searchlight never ends the run: being seen leads to a hide moment and continues.
- **AC5:** The first fight forces one reload, and the cover hint appears only after shots land near the player.
- **AC6:** Going down in the tutorial never shows a game-over; recovery is automatic as described.
- **AC7:** The adaptive tutor changes enemy speed, enemy count, health and hint count within limits defined in a data
  table (tunable without code).
- **AC8:** Skilled players (fast vault, ≥ 60% accuracy in the first fight) get the shorter path and finish both scenes
  in < 2 min; an average player finishes in ~3 min.
- **AC9:** Progress checkpoints (lane done, garage done) are reported to DR-008 so a crash resumes at the last checkpoint.
- **AC10:** Weapons and vest are fictional (no real trademarks); damage numbers come from the normal weapon data.
- **AC11:** Full realism (wet surfaces, rain, searchlight volumetrics) on strong phones; automatic fallback (D-65)
  on budget phones with the same layout and beats.
- **AC12:** Haptics for shots and hits follow the Haptics setting; sound indicators (built) work in the garage fight.

## Edge cases
| Case | Handling |
|---|---|
| Player refuses to shoot | Meera talks them through; after 30 s the bots try to flank; after 60 s Meera arrives early and the scene continues |
| Player shoots the dog | The game doesn't allow it (no damage to the dog; it runs off) |
| Player runs back down the lane | Soft boundary: the main road has police; they're steered back |
| Controls customised later | Hints read the current HUD layout (CBT-010) so they point at the right buttons |
| Left-handed HUD | Same; hints follow the layout |
| Very low fps | Fallback tier; the tutor also slows enemies slightly on low-fps devices so fairness holds |

## Safety, privacy & owner rules
- 18+ realistic violence, but no gore, no cruelty to animals, no harm to civilians.
- Fictional weapons and brands.
- D-94: every beat is an action; no cutscene longer than a few seconds.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Client (Lead):** `game/tutorial/lane.tscn`, `garage.tscn`, `TutorTuning` resource (`game/tutorial/tutor_tuning.tres`),
  `AdaptiveTutor` (reads hit/miss and time events, writes bot and hint parameters).
- **Offline:** runs on the client with local bots (the Training Range path), no server needed; progress syncs via DR-008.
- **Hints:** `HintOverlay` attaches to HUD buttons by action name.

## Telemetry
Time per scene; deaths/downs; hints shown per control; tutor adjustments made; skip of the short path; drop-off points.

## Test plan
- Headless sim: a scripted player and a "bad" scripted player both complete the lane and garage (tutor adjusts).
- Unit: hint-once rule; tutor bounds; no-game-over rule.
- Compile check; translations; screenshot of the garage fight at both tiers.

## Out of scope
Meera, the clue, the blackout and the boat (DR-009); server progress and rewards (DR-008).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P1 gunplay: the first pistol already uses full ballistics, real recoil pattern and real reload steps (mag out, mag in, slide release). P4: real cover poses and vaulting animations with hand placement on the wall.
