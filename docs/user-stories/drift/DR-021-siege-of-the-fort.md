# DR-021 — Siege of the Fort, every week

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 7 — Life in the city deepens | Lead | B | P1 | Match servers (built), crews (built), DR-013 (HQ defences), DR-020, sieges at scale (DR-052, later) | D-71, D-94, D-65, D-200 |

## Story
As a **crew that wants to prove itself**, I want **a weekly Siege of the Fort where one crew defends the old Fort and up
to 10 crews attack it through outer walls, courtyard and clock tower**, so that **every week ends with a huge, fair
battle whose result changes who owns the Fort and its perks**.

## Why it matters
A weekly anchor event gives the whole World a shared story and a goal for crews of every size. It is also the first
large-scale battle, the stepping stone to 100-player sieges (DR-052).

## Detailed flow
1. **Sign-up (during the week):** attacking crews register (max 10); the current holder defends. Sign-up shows each
   crew's size and rating.
2. **Preparation (24 h before):** the defender spends crew-bank money on fort defences (barricades, mounted lights,
   gate reinforcement); attackers buy ladders, breach charges and smoke.
3. **The siege (one scheduled night, ~45 min):**
   - **Phase 1: Outer walls.** Attackers breach a gate or scale walls; defenders hold battlements.
   - **Phase 2: Courtyard.** Close fights among ruins; medics run field posts.
   - **Phase 3: Clock tower.** The final objective: hold the tower's top for 3 minutes.
   Attacking crews compete with **each other** too: the crew holding the tower when the timer ends wins.
4. **Result:** the winner owns the Fort for the week: perks (a safe route through the Old City, Fort jobs for the
   week that pay in-game money when played (no income just for holding, D-94, D-200), a visible flag on the skyline). Titles and Memory Book moments for everyone who fought.
5. **After:** replays and highlights are available afterwards (for players who fought or missed it); there is no live
   spectator mode inside the game (D-94).

## Acceptance criteria
- **AC1:** Attackers max 10 crews; the defender may add allied crews up to the same alliance limits as wars (DR-054).
- **AC2:** Player count per siege starts at **up to 60** (Stage B launch) and grows to 100+ after load tests (DR-052).
- **AC3:** Phases advance by objectives (gates down, courtyard control, tower) with time limits as data.
- **AC4:** Defence and attack items are bought with crew-bank in-game money and have caps so money can't win alone.
- **AC5:** Spawns are protected and multiple; spawn camping is penalised (no score from kills near spawns).
- **AC6:** Attackers fighting each other is allowed and shown clearly (crew colours, tower holder banner).
- **AC7:** Fort ownership and perks are saved in the World (W1) and shown on the city skyline.
- **AC8:** If the defender has fewer online players, defender bots fill slots only if the defender enables them.
- **AC9:** No spectator mode inside the game; a replay/highlight file is generated after the siege.
- **AC10:** Full realism (stone, torches, rain, smoke) on strong phones; automatic fallback (D-65); particle caps in big fights.

## Edge cases
| Case | Handling |
|---|---|
| Only one attacking crew signs up | The siege runs; if none sign up, the defender keeps the Fort and gets a smaller reward |
| Server crash mid-siege | Pause and resume at the next scheduled slot with saved phase state |
| A mega-alliance signs up as 10 crews | Alliance limits (max 3 crews per side in coordinated alliances) and shared-tower rules: only one crew can win |
| Players overload low-end phones | Distant players as impostors; quality tier; capped effects |

## Safety, privacy & owner rules
- Siege chat and crew names go through text safety; war-insult rules (Step 18) apply.
- D-94: everyone present fights; replays afterwards only.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** `game/modes/siege/` stage machine (reusing the Job engine from DR-016), the Fort map, defence
  objects as server-authoritative props.
- **Server:** sign-up, scheduling and ownership through the World service (W1); replay files from server snapshots.

## Telemetry
Sign-ups, attendance, phase durations, winner distribution (concentration check), spawn-camp penalties.

## Test plan
- Bot sim of a 60-player siege with 4 crews in CI (short version) and a long nightly run; deterministic seeds.
- Unit: phase transitions, tower-hold timer, ownership write.
- Frame-budget test with 60 players on screen.

## Out of scope
War declarations (DR-053), 100+ siege engineering (DR-052), mercenaries (DR-054).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P6: walls take visible damage; smoke drifts with wind; P8: a 60-player fight uses distance-based gun sounds so you hear the battle around you correctly.
