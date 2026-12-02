# DR-087 — Heist Race and Mystery Race

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 29 — The League of Worlds | Lead | C–D | P1 | DR-085 (League ruleset), DR-055/056 (heists), M1/M2/M7 (mystery builder, Case Files), DR-086 (ratings) | D-97, D-94 |

## Story
As a **crew of planners or detectives**, I want **League formats where two crews race through the same seeded heist or
the same seeded mystery, and the fastest clean run or the fastest correct accusation wins**, so that **brains, teamwork
and speed can win championships, not just shooting**.

## Why it matters
These formats make the League unique and open it to small, clever crews. They reuse the heist and mystery systems
with strict fairness: same seed, same rules, timed.

## Detailed flow
**Heist Race**
1. Both crews get the **same seeded target** (layout, guards, security, twists) in **separate parallel instances**.
2. No scouting nights: a 3-minute planning phase with the full blueprint and guard routes (fair, equal info).
3. The run: 25-minute cap; scoring: time + cleanliness (alarm triggered, evidence left, bags lost).
4. Winner: best score; ties broken by time.

**Mystery Race**
1. Both crews get the **same seeded case** (M1) in parallel instances, with clue items in the same places.
2. Crews search, fight bots for clues (optional fights for some clues), decode and build the evidence board.
3. **Accusations:** max 2; a wrong one adds a 3-minute penalty.
4. 30-minute cap; winner: first correct accusation (penalties added).

**Head-to-head option:** a "contested" variant where both crews are in the **same** instance (Heist: rival crew twist;
Mystery: shared clue items) for finals.

## Acceptance criteria
- **AC1:** Both crews receive the same seed; parallel instances run on separate servers with synced start times.
- **AC2:** Heist Race scoring (time, alarm, evidence, bags) is computed server-side from the match log; the formula is data.
- **AC3:** Mystery Race uses solvability-checked seeds (M2); accusations are limited to 2 with a 3-minute penalty each.
- **AC4:** Planning phase info is identical for both crews.
- **AC5:** Contested variants exist for finals and use the same seeds and caps.
- **AC6:** Results write to League ratings (DR-086).
- **AC7:** Replays recorded (DR-085).

## Edge cases
| Case | Handling |
|---|---|
| One instance's server lags | Start times synced; if a server fails, both restart with a new seed |
| A crew leaks the seed to the other | Seeds are generated at start and never shown before |
| Bots behave differently in parallel instances | Deterministic bots from the shared seed |

## Safety, privacy & owner rules
- D-94: no spectating inside the game; outside broadcasts only. No betting (D-93).

## Tech notes
- **Game (Lead):** race wrappers around the heist and Case File modes, scoring, synced start, contested variants.
- **Server:** ratings (DR-086); seeds from DR-056 and M1.

## Telemetry
Race times; score distributions; accusation accuracy; contested vs parallel outcomes.

## Test plan
- Determinism test: the same seed in two instances produces identical bot behaviour and clue placement.
- Scoring unit tests; accusation penalty tests.

## Out of scope
League ruleset and referees (DR-085); ladders (DR-086).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (uses heist and mystery realism).
