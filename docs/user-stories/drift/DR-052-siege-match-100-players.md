# DR-052 — The siege match: up to 100 players, engineering and fair spawns

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 18 — Crew wars | Lead | B (60) → C (100+) | P0 | DR-021 (Fort siege), DR-053 (war score), DR-054 (mercenaries, alliances), Job engine DR-016, match servers (built), B-39 scaling report | D-84, D-65, D-94 |

## Story
As a **crew at war**, I want **a siege match on an enemy HQ or fort where attackers build ladders, breach charges and
smoke screens, defenders build walls and field hospitals, and up to 100 players fight with fair spawns**, so that
**our war ends in a planned, huge battle where preparation and teamwork matter as much as aim**.

## Why it matters
Sieges are the peak of crew warfare and the technical stress test of the game. Engineering gives builders, medics and
planners a role; fair spawns and objective scoring keep big fights from turning into spawn-camping.

## Detailed flow
1. **Scheduled:** a siege is booked at a city time during a war (DR-053) or by the weekly Fort (DR-021).
2. **Preparation (from the 24 h declaration):** both sides spend crew-bank money on siege items, placed in a
   **planning view** of the target map:
   - Defenders: walls, barricades, reinforced doors, mounted lights, sandbag nests, a field hospital, traps with warnings.
   - Attackers: ladders, breach charges, smoke launchers, a forward medic tent, an armoured truck (Stage C).
   Item caps per side keep money from deciding alone.
3. **The match (~30–45 min):** objectives from the war (vault, leader capture, control points); phases like the Fort.
   Engineers build/repair during the match (timed actions under fire); medics run field hospitals (faster revives).
4. **Spawns:** several protected spawn points per side, rotating as the front moves; spawn protection 3 s; no score
   for kills within the spawn radius.
5. **Scale:** Stage B launches at **up to 60 players**; Stage C targets **100+** after load tests (one big server or
   linked area servers).
6. **Result:** war score updates (DR-053); damage to the HQ is saved (repairable); everyone gets a Memory Book moment.

## Acceptance criteria
- **AC1:** Sieges reuse the Job stage engine (DR-016) with objectives from DR-053.
- **AC2:** Placed defences and siege items are server-authoritative props with health; building and repairing are
  timed actions interrupted by damage.
- **AC3:** Item caps per side and per item type are data; preparation shows remaining budget and caps.
- **AC4:** Spawn protection, rotating spawns and the no-score radius are enforced server-side.
- **AC5:** Field hospitals speed revives by a data factor; medics get role stats.
- **AC6:** Stage B: 60 players at ≥ 30 fps on reference phones (impostors for distant players, effect caps) and server
  tick stable at 30 Hz with 60 humans + bots.
- **AC7:** Stage C: 100+ players via a bigger server or linked area servers, after a bot load test passes.
- **AC8:** Defender bots fill empty defender slots only if the defenders choose; bot kills don't score war points.
- **AC9:** A server crash pauses the siege; it resumes at the next slot with saved props and score.
- **AC10:** Full realism (smoke, debris, lighting) on strong phones; automatic fallback (D-65) with the same rules.

## Edge cases
| Case | Handling |
|---|---|
| Defenders build an impassable wall | Every wall can be breached; generation of breach points per wall type |
| Attackers spam smoke | Smoke caps and launcher cooldowns |
| One side has far more players | Alliance caps; mercenaries ≤ 25% of a side; objectives need small teams |
| Low-end phones in 100-player fights | Distant players as markers; a "performance siege" tier |

## Safety, privacy & owner rules
- War chat rules (Step 18): insults removed; doxxing = permanent ban.
- D-94: every player has a combat or support action; no spectator mode.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** `game/modes/siege/` (extends job rules), placeable props (`game/props/siege/`), planning view
  scene, spawn rotation, field hospital; interest management for many players (send nearby players at full rate,
  far ones at low rate).
- **Server:** war data (DR-053), capacity per B-39.

## Telemetry
Players per siege; fps by device; server tick time; prop use; spawn-kill penalties; outcomes.

## Test plan
- Bot load test at 60 and 100 players in CI nightly; tick-time assertions.
- Unit: caps, spawn rules, prop health and repair.
- Screenshot at peak density at both tiers.

## Out of scope
War declaration and scoring (DR-053); mercenary and alliance rules (DR-054).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P6: barricades and walls break progressively; P10: 60–100 players stay smooth with impostors and sound LOD.
