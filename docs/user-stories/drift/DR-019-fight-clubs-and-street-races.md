# DR-019 — Fight clubs and street races

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 7 — Life in the city deepens | Lead | B | P1 | DR-020 (lives and ranks), vehicles W12, traffic W11, match servers (built), DR-017 (Heat) | D-71, D-93, D-94, T-19 |

## Story
As a **player in my first month**, I want **underground fight clubs with real hand-to-hand combat and illegal street
races through live traffic that the police can crash**, so that **I have new lives (fighter, racer) with their own skill,
rank and danger beyond gunfights**.

## Why it matters
Variety keeps the first month exciting, and each life gives a different type of player a way to shine. Both modes are
high-skill and high-risk, with no betting (D-93) and nobody watching from the side (D-94): everyone present takes part.

## Detailed flow
**Fight clubs**
1. Hidden venues (a basement under the fish market, a rooftop cage) unlock for fighter-life players or by invitation.
2. **Melee system:** strikes (light/heavy), blocks, dodges, grapples and throws, with a stamina bar; timing and
   reading the opponent beat button-mashing.
3. **Formats:** 1v1 duels, 2v2 tag fights, and **brackets** (8 or 16 players) where everyone in the venue is in the
   bracket; between rounds, waiting players are in a **warm-up ring** sparring with each other or bots (no spectator seats).
4. **Police raids:** fight clubs are illegal; police players (Stage B) can raid a venue mid-bracket; fighters scatter
   or fight their way out; the bracket resumes elsewhere.
5. Rewards: fighter-life XP and rank, titles ("Iron Jaw"), in-game money from the organiser's purse, reputation.
   **No betting of any kind.**

**Street races**
1. Racers find races on the city map (flares at a meeting point) or organise one at a garage.
2. **Courses** through live traffic: highways, markets, tunnels, the docks; checkpoints; shortcuts.
3. **Contact racing:** ramming allowed; weapons off by default (an organiser can enable "outlaw" races where
   passengers can shoot).
4. **Police:** a race raises Heat; police players and AI police set roadblocks and chase; a busted racer is arrested.
5. Rewards: racer-life XP and rank, titles, car parts, in-game prize money from entry fees (fixed purse, no wagers).

## Acceptance criteria
- **AC1:** Melee combat runs on the authoritative server with hit detection by the server; inputs go through
  InputCommand and `PlayerBody.apply_command()` (T-19).
- **AC2:** Melee has light/heavy strikes, block, dodge, grapple/throw and stamina; a data table tunes damage, timings and
  stamina costs.
- **AC3:** Brackets of 8 and 16 run in one venue session; eliminated players can re-queue into the warm-up ring or
  leave; **there are no spectator seats or spectator cameras in the venue.**
- **AC4:** No betting exists: no wagers, no odds, no purses funded by spectators (D-93). Purses come only from the
  organiser's in-game money or the game's reward table.
- **AC5:** Races support 2–12 cars, checkpoints and live traffic; finishing order is server-decided.
- **AC6:** Ramming is allowed; weapons are off by default and can be enabled only in "outlaw" races, which raise Heat more.
- **AC7:** Races and fight clubs raise Heat (DR-017); police players can join as chasers/raiders (Stage B).
- **AC8:** Rewards feed the fighter and racer lives (DR-020); no reward gives combat power beyond normal progression.
- **AC9:** Disconnects: a racer who drops is removed; a fighter who drops forfeits the round, not the bracket's rewards already earned.
- **AC10:** Full realism (sweat, cage lighting, wet roads, headlights, motion blur) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Matchmaking a beginner against a champion | Duels by skill rating; brackets are seeded by rating |
| Fight-club griefing (attacking outside the ring) | Venue rules: only ring fights count; outside attacks raise Heat and get the attacker removed |
| Race spawn ramming at the start | 3 s ghosting at the start line |
| Traffic too heavy on low-end phones | Traffic density follows the quality tier |
| A raid ends a bracket early | Earned rewards stay; the bracket can resume at a new venue within 10 min |

## Safety, privacy & owner rules
- 18+ realistic fighting without gore; knockouts, not injuries shown in detail.
- D-93: no betting, no odds, no wagers. D-94: everyone present plays (warm-up ring instead of seats).
- Fictional cars and brands.

## Tech notes
- **Game (Lead):** melee module (`game/combat/melee/`) with animations and server-side hit windows; fight-club venue
  maps; race mode (`game/modes/race/`) using vehicles (W12) and the traffic system (W11).
- **Server:** brackets and race lobbies as match types on the existing servers; results to Nakama (lives, Heat).

## Telemetry
Fight-club sessions, bracket completion, melee move usage; race starts, finish rates, crashes, police busts.

## Test plan
- Sim: bot fighters complete a 16-bracket; bot racers complete a course with traffic; deterministic seeds in CI.
- Unit: melee timings and stamina; finishing order; Heat increments.
- Compile check; frame-budget test for traffic.

## Out of scope
Lives and ranks data (DR-020); police life (DR-058); vehicles and traffic systems themselves (W11, W12).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P4 animation: melee needs real hit reactions (procedural flinch on the hit bone, stagger, knockdown); P3: race cars use real suspension and tyre grip (Jolt vehicle) with wet-road grip loss.
