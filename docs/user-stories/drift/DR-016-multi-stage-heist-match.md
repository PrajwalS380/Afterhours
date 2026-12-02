# DR-016 — The crew's first big night: the multi-stage heist match

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 6 — The crew's first big night | Lead | A (match type) → B (police players, Heat, World) | P0 | DR-015 (plan), DR-017 (Heat), DR-018 (crew bank), match servers (built), BotBrain (built), vehicles W12 (Stage B; Stage A uses rooftops/boat) | D-70, D-65, D-93, D-94 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Stage A cut:** the heist match runs without Heat (DR-017); police are bots. Heat, police players and the World come in Stage B.

## Story
As a **crew going on our first big job together**, I want **a match in stages (approach, breach, hold the vault,
escape) where our plan changes the mission, the police arrive and rival crews can hijack our loot**, so that **we feel
like a real team pulling off something bigger than a Clue Hunt**.

## Why it matters
This is the first time the whole crew plays as a team, with roles that matter. It introduces the match engine that
later powers full heists (Step 19), sieges (Step 18) and events: a **multi-stage match** with objectives that change
as the match goes on.

## Detailed flow
1. **Plan → loadout:** the plan from DR-015 sets the target (the **Glass Towers bank vault**, or a Turf War on the Docks)
   and the approach chosen at the planning table:
   - **Quiet night entry** (fewer guards, the alarm is the threat);
   - **Loud entry** (breach charges, faster but the police come sooner).
2. **Stage 1 — Approach:** reach the building; lookout spots guards; driver positions the escape route (rooftop line or
   boat in Stage A, car in Stage B).
3. **Stage 2 — Breach:** the hacker solves a short mini-puzzle (DR-057 style) **under fire**; or the loud team blows
   the door. Alarm states: silent → loud.
4. **Stage 3 — Hold the vault:** drill timer (60–120 s); defend against guards and arriving police (AI police in
   Stage A; **real police players on duty + AI police** in Stage B). The medic keeps people up.
5. **Stage 4 — Escape:** loot bags slow the carrier; escape by rooftop, boat or car. **Rival crews** queued for the same
   night can **hijack** the loot during the escape (they enter the match at the escape stage).
6. **The Insider (optional, Stage B, Step 22 rules):** one member may secretly hold an Insider task from the game
   (e.g. plant a tracker on the loot). Suspicion and a crew vote happen afterwards (DR-066).
7. **Result:** loot reaches the safehouse → crew bank (DR-018) as **dirty money** to launder later (Step 24);
   a vault clue joins the Great Mystery; Heat rises (DR-017); everyone gets a Memory Book moment ("The Glass Towers job").

## Acceptance criteria
- **AC1:** A new match type "Job" runs on the existing authoritative match server with **stages** defined as data
  (objectives, timers, spawn waves, transitions); the same engine is reused by later heists and events.
- **AC2:** The approach chosen in the plan changes the guard count, alarm state and police timer.
- **AC3:** The breach can be done by the hacker puzzle **or** by breach charges; both work; the puzzle can be
  interrupted by damage and resumed.
- **AC4:** The vault hold has a visible drill timer; the drill can be stopped by guards/police and restarted.
- **AC5:** Loot bags reduce the carrier's movement speed by a data value (default −10% per bag), applied inside
  `PlayerBody.apply_command()` via a carried-weight modifier (T-19), never by separate movement code.
- **AC6:** Only authority bodies pick up loot and deal damage (CLAUDE.md net rules).
- **AC7:** Rival crews in the queue can join at the escape stage with a clear arrival warning to the job crew
  (10 s), and may take bags by downing the carrier.
- **AC8:** Police: AI police in Stage A with tunable response; in Stage B, police players on duty can be dispatched
  into the match (DR-058) with the same rules.
- **AC9:** Per-role contribution stats (getaway time, revives, puzzle time, vault defence) are written in the match report.
- **AC10:** Loot becomes dirty in-game money in the crew bank (DR-018); no real money and no gambling elements (D-93).
- **AC11:** Bots can fill empty crew slots only if the plan allows; bot slots earn no share.
- **AC12:** Full realism (bank interior, rain, sirens, glass) on strong phones; automatic fallback (D-65) on budget phones.

## Edge cases
| Case | Handling |
|---|---|
| A member disconnects mid-job | Reconnect within 2 min to the same stage; else a bot holds their slot; their share is held until the end |
| The whole crew goes down in the vault | The job fails; Heat rises less; scouting info is kept for a retry |
| Rivals arrive but the crew already escaped | Rivals get a short chase if a carrier is still on the map; otherwise no join |
| A stage soft-locks (bug) | A server watchdog moves to the next stage after the stage's max time + 60 s and logs it |
| Low-end phone in the vault fight | Fallback tier; particle caps on sparks and glass |

## Safety, privacy & owner rules
- Fictional bank, brands and weapons. No real-money loot, no gambling (D-93).
- Insider tasks never use dating or partner data (Step 22 rule).
- D-94: every stage is action; no waiting rooms longer than a few seconds.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Server/game (Lead):** `game/modes/job/` with `job_rules.gd` (stage machine), `job_config.gd` (tuning as data, like
  `last_call_config.gd`), map `game/scenes/glass_towers/` (same layout rule as SYS-W4) (Stage A greybox, later realism pass).
- **Protocol:** stage changes and objective states in the snapshot; loot bag ownership server-side.
- **Bots:** BotBrain profiles for guards and AI police.
- **Reports:** match report extended with per-role stats → Nakama (built report path).

## Telemetry
Approach choice split; stage durations; success rate; hijack attempts and success; police intercepts; per-role stats.

## Test plan
- Deterministic sim `tests/integration/job_sim.tscn -- --seed N` with bots for crew, guards, police and a rival crew;
  CI runs 2 seeds and requires at least one success and one hijack across them.
- Unit: stage transitions, carried-weight modifier, loot authority rules.
- Compile check; screenshot of the vault at both tiers.

## Out of scope
Scouting nights and twists (DR-055), the heist generator (DR-056), Heat rules (DR-017), laundering (DR-071).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P1 gunplay: penetration by material (glass, drywall, car doors) and ricochet; P6: glass shatters, bullet holes and sparks; P8: alarms, sirens and gunshots echo differently inside the bank and on the street.
