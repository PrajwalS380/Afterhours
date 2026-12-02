# DR-090 — Iron Worlds and retired legends as mentors

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 30 — Your legend | Agent B | C–D | P2 | DR-089, DR-088, World manager D1 | D-98 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player who wants the highest stakes**, I want **opt-in Iron Worlds where a character can fall for good in marked high-stakes fights**, and as **a retiring player**, I want **my character to live on as an NPC mentor**, so that **legends have real endings and real legacies**.

## Why it matters
Permanent stakes create the strongest stories for players who want them; retirement keeps characters present in the World.

## Detailed flow
1. Iron Worlds: opt-in, clear warnings, max 1 Iron character per House at a time; only fights marked 'iron' can cause a permanent fall.
2. A fallen Iron character becomes a statue and a dossier chapter; legacy rewards, no power.
3. Retirement (normal Worlds): 7-day undo; the character becomes an NPC mentor with lines written by us, giving tips and contracts in their style.
4. Banned players' statues and mentors are removed.

## Acceptance criteria
- **AC1:** Opt-in with a double confirmation and a cool-down before the first iron fight.
- **AC2:** Iron falls only from marked fights.
- **AC3:** Retirement undo within 7 days, once.
- **AC4:** Mentor NPC lines from our templates only (no player-written text).
- **AC5:** Ban removes statues and mentors.

## Edge cases
| Case | Handling |
|---|---|
| Iron fall from a bug | Admin restore with logs |
| Player regrets Iron | Can leave Iron before the first iron fight |

## Safety, privacy & owner rules
- Clear warnings; no real-world death references; distress → safety resources first.

## Tech notes
- `server/src/social/legacy.ts`.

## Telemetry
Iron participation, falls, retirements, undo rate.

## Test plan
- `social_legacy.test.js`: opt-in, marked fights only, undo, ban removal.

## Out of scope
Houses and dossiers (DR-089).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: statues in real materials.
