# DR-047 — The World's choice: the ending vote and outcome

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 16 — The end of the Chain | Agent B | D | P0 | DR-046, DR-080 (faction strength), DR-032 (voting patterns), integrity.ts | D-80 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player at the end of a Chain**, I want **my vote, my faction's strength and the final siege to decide together whether we stop the Drift, take control of it or let it run**, so that **the ending is earned by the whole World and can't be rigged**.

## Why it matters
The ending decides the next Chain (DR-083). It must combine democracy (vote), gameplay (siege) and faction effort, with strong anti-fraud.

## Detailed flow
1. The vote opens a week before the Final Night: three options; one vote per character with Trust Level ≥ 2 and ≥ 30 days in the World.
2. Faction strength: Resistance vs Syndicate influence at the end (from DR-080) converted to points.
3. The final siege result (DR-046) gives points to the side that holds the engine.
4. Outcome = weighted sum (vote %, faction points, siege points; weights as data); the result is stored and drives the ending sequence.
5. Epilogue data: the margin, who held the engine, top contributors (opt-in display).

## Acceptance criteria
- **AC1:** Eligibility enforced; secret ballot; alt signals can void votes before the count.
- **AC2:** Weights and thresholds are data and published before the vote.
- **AC3:** Outcome computed server-side once, stored immutably, and readable by the ending event.
- **AC4:** Ties broken by the siege result.
- **AC5:** Results and margins public; individual votes secret.
- **AC6:** Admins can postpone (not change) the outcome for technical reasons.

## Edge cases
| Case | Handling |
|---|---|
| Vote brigading by new accounts | Eligibility minimums and alt detection |
| Siege server failure | Siege points computed from the last saved state |

## Safety, privacy & owner rules
- Secret ballot; anti-fraud.

## Tech notes
- `server/src/social/ending.ts`: `ending_vote`, `ending_compute` (admin/maintenance), `ending_get`.

## Telemetry
Turnout, outcome margins, voided votes.

## Test plan
- `social_ending.test.js`: eligibility, weighting, ties, immutability, fraud voiding.

## Out of scope
The Final Night event (DR-046).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
