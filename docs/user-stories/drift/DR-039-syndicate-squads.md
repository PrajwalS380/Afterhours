# DR-039 — Syndicate squads with real tactics

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 13 — The Ashfall Rift | Lead | C (first squads) → D (Rift scale) | P0 | BotBrain (built, T-21), DR-038 (truces, difficulty), match servers (built) | D-77, D-94, T-21 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** first squads (Stage C) work without truces; DR-038 truces and scaling are added in Stage D.

## Story
As a **player in the Rift**, I want **the Syndicate's own elite squads to hunt us with real tactics (flanking,
suppression, snipers) and drop Syndicate tech and clues**, so that **the story's villain finally fights back, and rival
crews sometimes have to fight together**.

## Why it matters
Until now the Syndicate was a mystery. Squads make it a real enemy, create shared-threat moments (truces) between
rivals, and give PvE fights for players who want a break from PvP, without becoming easy farms.

## Detailed flow
1. **Squad types:** Assault (push and breach), Suppression (pin with LMG fire and smoke), Marksman (overwatch from
   high ground), Hunter (tracks players by sound/footprints), Engineer (deploys turrets/mines with warnings).
2. **Tactics:**
   - **Flank:** one group pins, another circles using cover and tubes;
   - **Suppress:** sustained fire on a player's cover makes peeking dangerous (screen effects, accuracy penalty);
   - **Retreat and regroup** when losing;
   - **Use the environment:** lure players into gas or lava paths, trigger collapses.
3. **Scaling:** squad size and skill scale with the number and skill of players nearby (DR-038 reads the World).
4. **Drops:** Syndicate tech looks (cosmetic variants), clue items (story), crafting minerals; **never** weapon power.
5. **Shared threat:** when a squad attacks multiple crews, DR-038 offers a truce window; squads target whoever is
   strongest, which pushes rivals to cooperate.

## Acceptance criteria
- **AC1:** Squads are BotBrain agents producing InputCommands only (T-21); movement through `apply_command()`.
- **AC2:** BotBrain gains a squad coordinator (shared goals: pin, flank, overwatch, retreat) with roles per bot.
- **AC3:** Suppression applies a measurable penalty to suppressed players (accuracy, sway) and is visible on screen.
- **AC4:** Squads use cover points and flanking paths from map data (nav mesh + cover markers).
- **AC5:** Squad difficulty parameters come from DR-038 per World and per encounter; never higher than a defined maximum.
- **AC6:** Drops are cosmetic, clues or survival crafting materials only.
- **AC7:** Squads never camp respawn points or the safe camps; they retreat from safe zones.
- **AC8:** A bot-sim benchmark: a 4-player bot crew of average skill wins ≥ 55% of standard encounters and a weak crew
  ≥ 35% (tunable targets).
- **AC9:** Server cost: squad AI runs within the match server's frame budget (data cap on bots per server).

## Edge cases
| Case | Handling |
|---|---|
| Players farm squads | Drops have daily caps per player; repeated farming lowers drop rates |
| Squads too strong for a weak World | Adaptive difficulty (DR-038); reinforcement events help players |
| Squad stuck on geometry | Stuck detection teleports to a nearby nav point out of sight |
| Bots dominate PvP fights by accident | Squads attack all crews and leave when a PvP fight is dominant (they don't decide PvP) |

## Safety, privacy & owner rules
- A fictional villain faction; no real-world extremist imagery.
- D-94: squads create action; no passive PvE grind loops (caps).

## Tech notes
- **Game (Lead):** `game/bots/squad_coordinator.gd`, new BotBrain behaviours, cover markers in maps, suppression
  effect in the weapon system.
- **Tuning:** `squad_config.gd` with per-type parameters; tested in `bot_sim.tscn`.

## Telemetry
Encounter win rates by crew skill; squad type effectiveness; truces triggered by squads; drop farming signals.

## Test plan
- `bot_sim.tscn -- --scenario squad` deterministic encounters in CI (2 seeds) checking win-rate bands.
- Unit: suppression math, coordinator role assignment, stuck recovery.
- Performance: server frame time with max bots.

## Out of scope
Truces and difficulty service (DR-038); villain bosses from real players (DR-081).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P7 AI: real squad tactics (cover, suppression, flanking, callouts in Hinglish) are the biggest realism gain for bots.
