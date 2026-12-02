# DR-061 — The prison: life inside

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 21 — Jail, escape and redemption | Lead | B | P1 | DR-062 (sentences, fines, bail), DR-060 (verdicts), melee DR-019, streaming W3 | D-87, D-65, D-94 |

## Story
As a **player sentenced to jail**, I want **a short sentence in a real prison with a yard, a workshop, a library and
contacts to make, plus fist fights and deals**, so that **losing in court hurts in the story but my evening stays fun**.

## Why it matters
Jail must never feel like being locked out of the game. A short, active prison life turns punishment into a new
setting with its own goals (time off, skills, contacts, the escape).

## Detailed flow
1. **Arrival:** after a guilty verdict (DR-060) the player chooses **serve** or **pay the fine** (DR-062). Serving
   brings them to the island's prison (Kalapur Central first): intake, uniform, a cell.
2. **Places and actions:**
   - **The yard:** fist-only fights (melee DR-019), respect gained or lost; NPC gangs control corners.
   - **The workshop:** jobs that cut time (up to 30%, DR-062): assembling, repairing, a quick crafting mini-game;
     makes contraband or tools with risk.
   - **The library:** short lessons that unlock skills (lock-picking, law basics that help in later trials).
   - **The mess hall:** deals and contraband trading in prison tokens (fictional); guards search randomly.
3. **Prison reputation:** respect from fights and deals unlocks protection and contacts (NPCs who give tips and jobs after release).
4. **Guards:** NPC guards plus police players on guard duty (a police duty, DR-058); guards can search, confiscate and
   send to solitary (a short time add).
5. **Leaving:** walk out at the gate when the time is served (a Memory Book moment; the crew can wait outside), or
   escape (DR-063).

## Acceptance criteria
- **AC1:** The prison is a streamed island location with yard, workshop, library, mess hall and cells, built from a
  shared kit.
- **AC2:** Sentence time counts down in real time from the server (DR-062), including while offline; the HUD shows time left.
- **AC3:** Workshop jobs reduce time up to the cap; each job takes 1–3 min of active play.
- **AC4:** Yard fights use the melee system; no weapons inside; serious-injury content is absent (knockouts only).
- **AC5:** Library lessons unlock skills recorded through DR-020 (capped per week).
- **AC6:** Contraband trading uses prison tokens only (no real or purchasable currency), with search risk.
- **AC7:** Prison reputation unlocks at least 3 contact NPCs with post-release jobs.
- **AC8:** Blocked players can't share a cell and can't trade with each other; a "safe cell" option exists for anyone
  feeling targeted (a moderated request).
- **AC9:** Leaving at the gate triggers a Memory Book prompt and notifies the crew (if crew notifications allowed).
- **AC10:** Full realism (concrete, fluorescent light, rain over the yard) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| A prisoner is bullied repeatedly | Safety tools; guards intervene; safe cell; moderators |
| Players farm prison skills | Weekly caps; skills require serving real sentence time |
| Server restart in jail | Timer saved; resume in the cell |
| Everyone in a crew jailed at once | The crew's HQ and plans continue; wars continue (jail doesn't stop war score) |

## Safety, privacy & owner rules
- **No torture, no sexual violence, ever.** Crime-drama setting, not a punishment simulator.
- Safety tools fully active; a safe-cell option.
- D-94: every place has actions; no idle waiting room.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** `game/scenes/prison_kalapur/`, prison interactables, guard bots (BotBrain profile), prison-token items.
- **Server:** sentence timers (DR-062), skills (DR-020), reputation counters.

## Telemetry
Time served vs fines paid; workshop use; yard fights; skills learned; safe-cell requests.

## Test plan
- Unit: timers with offline time; workshop cap; trading restrictions for blocked pairs.
- Bot sim: a prisoner bot completes jobs and leaves at time.
- Screenshot at both tiers.

## Out of scope
Sentence rules (DR-062); escapes and the manhunt (DR-063).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: real concrete, fluorescent tubes, ventilation sounds; no harmful content.
