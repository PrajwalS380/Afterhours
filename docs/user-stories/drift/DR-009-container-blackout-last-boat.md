# DR-009 — Meera, Container 3-17, the blackout and the last boat

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 3 — First night | Lead | A | P0 | DR-007, DR-008, throwables (built), revive/meds (built), power cuts and LAST CALL extraction (built), clue items M3 | D-67, D-65, D-94 |

## Story
As a **new player who just survived the garage**, I want **to meet Meera, fight beside her, find the first clue in the
container maze, hold it under fire and escape on the last boat as the city goes dark**, so that **I learn duo play,
reviving, grenades and the Find → Fight → Hold → Decode loop, and I end the night wanting to know who stopped the clock**.

## Why it matters
This is where the game's unique idea (clues you fight over, a mystery that's yours) is taught. Meera is the voice from
the call, which pays off the intro, and becomes the player's AI partner until they find people.

## Detailed flow
1. **Meera (~2 min): partner play, revive, meds.** Meera appears: rain jacket, a cut on her eyebrow, sharp humour
   (*"So you're the one they're scared of. Hm. Not impressed yet."*). Her voice is the caller's voice from DR-001.
   - A short fight on the dock road: Meera covers, calls enemies and pings positions; the player learns the ping wheel.
   - Meera is hit and goes down on purpose: the player **revives** her (hold the revive button), then uses a medkit.
2. **The first clue (~3 min): Find → Fight → Hold → Decode, grenades.**
   - **Find:** Container 3-17 (the number from the window frame in DR-001, seeded per player). Players who noticed the
     number get Meera's line *"You saw it too, didn't you?"*
   - **Fight:** another duo (bots) comes for the ledger page; a 2v2 in the container maze. A **smoke grenade** lets them
     cross the open yard; a **frag** clears a corner (the arc preview is taught once).
   - **Hold:** carrying the ledger puts the player **on the enemy map for 60 s**; they must survive while it uploads
     to Meera's phone.
   - **Decode:** a 20-second puzzle: the ledger page has a cipher line; matching 3 symbols to the shipping manifest on
     a container reveals a name and a time. The seeded truth makes these details differ per player.
3. **The blackout and LAST CALL (~2 min): power cuts, extraction.** 3:50 AM: the power dies district by district
   (the built power-cut system); siren; *"Extraction at the old jetty. Last boat. GO."* A final run, a crane collapsing
   behind them, a jump onto the moving boat. If the player lags, Meera reaches out and pulls them aboard (no fail).
4. **Dawn (~1 min): the hook.** The boat slides out; the sky goes from black to deep blue; Kalapur's lights go out one
   by one; the Fort clock still reads 3:17. Meera: *"You did okay. Tomorrow night they'll know your name. And I still
   don't know who stopped that clock."* The first Memory Book entry is saved: "The night it started". → Step 4.

## Acceptance criteria
- **AC1:** Meera is a BotBrain-driven duo partner (T-21) using a "companion" profile: covers, pings, follows and
  revives; she never steals kills or solves puzzles for the player.
- **AC2:** The revive and medkit are forced once (Meera goes down at a fixed beat) and use the normal systems.
- **AC3:** The container number equals the seeded window number from DR-001; the special line plays only if
  "noticed" was recorded.
- **AC4:** The clue is a real clue item (M3) picked up only by the authority body; holding it marks the holder on the
  enemy map for 60 s, the same rule as Clue Hunt (M4).
- **AC5:** The smoke and frag uses are taught with the existing arc preview; each throwable is given once, with a
  refill if wasted.
- **AC6:** The decode puzzle is solvable in ≤ 20 s by average players, has a hint after 15 s, and its answer comes from
  the player's seeded truth (DR-008 stores it).
- **AC7:** The blackout uses the built power-cut system and the boat extraction uses the LAST CALL extraction rules
  with an assist (pull-aboard) so it can't fail.
- **AC8:** The ending lines and the Memory Book entry are saved (DR-008); the Memory Book entry is private by default.
- **AC9:** The whole first night (DR-007 + DR-009) takes **10–12 min** for an average player and is resumable at each
  checkpoint (Meera met, clue found, clue held, decoded, boarded).
- **AC10:** Translations for every line (en / hi / Hinglish); captions always available.
- **AC11:** Full realism (rain, container yard lighting, blackout, dawn sky) on strong phones; automatic fallback (D-65)
  with the same beats on budget phones.
- **AC12:** The player can replay the first night later from the hideout (DR-010) as "Night zero", without rewards.

## Edge cases
| Case | Handling |
|---|---|
| Player lets Meera bleed out | She doesn't die: after 30 s she gets up on her own: *"Thanks for nothing."* (a line, no penalty) |
| Player throws the frag at Meera | No friendly fire in the tutorial; she comments |
| Player can't solve the decode | Hint at 15 s; at 40 s Meera solves it with a line about it |
| Player dies while holding the clue | Respawn at the last checkpoint with the clue still in the yard |
| Player takes too long before the boat | The boat waits; the crane falls only when the player starts the run |
| App killed at the boat | Resume at "boarded" with the dawn scene |

## Safety, privacy & owner rules
- Meera's look and voice are fictional; no real person. Fictional weapons.
- No gore; downed and revive are stylised.
- D-94: everything is a playable action except the 1-minute dawn, which ends with the hook and a button.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Client (Lead):** `game/tutorial/docks_meera.tscn`, `container_yard.tscn`, `jetty_extraction.tscn`; Meera as a
  `BotBrain` companion profile; the decode puzzle as a small touch scene shared with the Clue Hunt decode UI (M4).
- **Seeded truth:** the name and time from the ledger come from the player's tutorial seed (DR-008), and seed the first
  Case File later.
- **Offline-capable** (local bots), progress synced through DR-008.

## Telemetry
Completion rate and time per checkpoint; revive success; grenade use; decode time and hint use; boat assist use;
"noticed number" line plays.

## Test plan
- Headless: a scripted player completes the whole night; a passive player still completes it (assists trigger).
- Unit: seeded container number = window number; decode answer from seed; checkpoint resume.
- Screenshot of the yard and the dawn at both tiers; translations; compile check.

## Out of scope
Server-side progress and rewards (DR-008); the live city (Step 4).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3 world: the container yard is built from real container dimensions, rust and paint-chip CC0 materials, puddles with reflections, sodium yard lights. P6 destruction: the crane collapse is physics-driven debris (Jolt) with baked hero motion.
