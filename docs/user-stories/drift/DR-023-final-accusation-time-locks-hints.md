# DR-023 — The final accusation: seeded truth, time-locks, escalating hints

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 8 — Great Mystery endgame | Agent B | B–C | P0 | Mystery builder M1/M2, M6 answer checking, World service W1, DR-022 | D-51, D-72 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** this story builds the accusation and scheduling the Drift night (DR-022, Stage C) will use; DR-022 is a consumer, not a prerequisite.

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a crew holding most of the Great Mystery's clues**, I want **to make a final accusation the server checks against my World's seeded truth, with time-locked final clues and hints if the World is stuck**, so that **the season's climax is fair, can't be spoiled from other Worlds, and always ends**.

## Why it matters
The Great Mystery is the season's spine. Its answer must be secret (server-only), verifiable, unspoilable across Worlds (seeded truth, D-51), and guaranteed to finish (escalating hints).

## Detailed flow
1. Each World has a seeded truth (who, how, where, why) and a clue set created by the mystery builder and verified by the solvability checker.
2. The final clues unlock on city-time conditions (time-locks): 'the storm night', 'low tide at 3:17'.
3. A crew (or alliance) submits a **final accusation** (structured: suspect, method, place, motive) at a specific location (opening the final vault).
4. Correct → the Drift is scheduled for a weekend night (announced days ahead); wrong → Heat, a cooldown and hints to rivals.
5. If the World is stuck (no progress for N real days, data), **escalating hints** release: louder clues, NPC rumours, a public clue drop.

## Acceptance criteria
- **AC1:** The truth is stored server-side only; no client payload ever contains it.
- **AC2:** Accusations are structured (no free text) and compared exactly to the truth.
- **AC3:** Attempts limited per crew per week (data) with cooldown after a wrong attempt.
- **AC4:** Time-locks evaluate city time from the night clock (DR-050).
- **AC5:** Stuck detection uses progress metrics; hint levels escalate on a schedule (data).
- **AC6:** Drift scheduling stores the date, notifies the World and is cancellable by admins.
- **AC7:** Every accusation is logged in the World log.
- **AC8:** Different Worlds have different truths for the same template (seed).

## Edge cases
| Case | Handling |
|---|---|
| Two crews accuse correctly at the same time | First server-accepted write wins; the other gets 'second' recognition |
| Answer leaked from another World | Seeds differ per World |
| Admin needs to postpone the Drift | Admin RPC with reason |

## Safety, privacy & owner rules
- No real people in mysteries.
- Accusation results don't reveal private data.

## Tech notes
- `server/src/mystery/` (extends SYS-M1/M2/M6 and SYS-W13): `mystery_final_accuse` (a separate RPC from the case-level `mystery_accuse` in SYS-M6), `mystery_progress`, hint scheduler in the World tick; storage per World. The accusation slots are the template's slots (SYS-M1), not a fixed list.

## Telemetry
Attempts, wrong-answer rate, time to solve, hint levels reached.

## Test plan
- `mystery_accuse.test.js`: truth secrecy, structured compare, limits, time-locks, hint escalation, race of two correct answers.

## Out of scope
The Drift set piece (DR-022); history (DR-024).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
