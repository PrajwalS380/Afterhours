# DR-066 — The accusation vote and the traitor mark

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 22 — The Insider | Agent B | C | P1 | DR-065, crews.ts | D-88 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a crew that suspects a spy**, we want **a vote that needs evidence and two-thirds of active members, with clear outcomes (kick and a season mark, or an apology and a trust cost)**, so that **accusations are serious and false ones hurt the accuser**.

## Why it matters
Without rules, accusations become bullying. Evidence requirements and costs make the hunt fair.

## Detailed flow
1. An officer opens an accusation with ≥ 2 evidence items (traces, logs).
2. Active members vote within 24 h; 2/3 needed.
3. Guilty: kick + 'traitor' mark for the season (visible on profile, fades); not usable in chat titles.
4. Not guilty or wrong: the accused gets an apology reward (in-game money) and the crew loses 20 trust points.
5. The accused can respond with a statement (filtered) before the vote.

## Acceptance criteria
- **AC1:** Evidence requirement enforced.
- **AC2:** Vote eligibility: members active in the last 7 days.
- **AC3:** Outcomes applied atomically; marks expire at season end.
- **AC4:** Harassment around marks is reportable; marks can't be referenced in names.
- **AC5:** Accusation cooldown per member (no repeated accusations of the same person within 7 days).

## Edge cases
| Case | Handling |
|---|---|
| The accused is the leader | Officers can open; leadership passes if guilty |
| Vote ties | Not guilty |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/accuse.ts`: `accuse_open`, `accuse_vote`, `accuse_result`.

## Telemetry
Accusations, guilty rate, false-accusation costs.

## Test plan
- `social_accuse.test.js`: requirements, thresholds, outcomes, cooldowns.

## Out of scope
Handlers and traces (DR-065).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
